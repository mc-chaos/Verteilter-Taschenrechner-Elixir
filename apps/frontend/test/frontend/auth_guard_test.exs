defmodule Frontend.AuthGuardTest do
  @moduledoc """
  Unit and plug tests of `Frontend.AuthGuard`: actor extraction from the
  session, the 401/403 plugs and the LiveView `on_mount` redirects.
  """

  use ExUnit.Case, async: true

  import Phoenix.ConnTest
  import Plug.Conn

  alias Frontend.AuthGuard

  defp authenticated_conn(subject, roles) do
    build_conn()
    |> init_test_session(%{"subject" => subject, "roles" => roles})
  end

  defp json_conn do
    build_conn()
    |> put_req_header("accept", "application/json")
  end

  describe "actor_from_session/1" do
    test "reads string keys and normalizes roles" do
      assert AuthGuard.actor_from_session(%{"subject" => "alice", "roles" => ["admin", "user"]}) ==
               %{subject: "alice", roles: ["admin", "user"]}

      assert AuthGuard.actor_from_session(%{"subject" => "alice", "roles" => "user"}) ==
               %{subject: "alice", roles: ["user"]}

      assert AuthGuard.actor_from_session(%{"subject" => "alice", "roles" => ["user", "", 7]}) ==
               %{subject: "alice", roles: ["user"]}

      assert AuthGuard.actor_from_session(%{"subject" => "alice"}) ==
               %{subject: "alice", roles: []}
    end

    test "reads atom keys and rejects missing or empty subjects" do
      assert AuthGuard.actor_from_session(%{subject: "alice", roles: ["user"]}) ==
               %{subject: "alice", roles: ["user"]}

      assert AuthGuard.actor_from_session(%{"subject" => ""}) == nil
      assert AuthGuard.actor_from_session(%{}) == nil
      assert AuthGuard.actor_from_session(nil) == nil
      assert AuthGuard.actor_from_session("not-a-map") == nil
    end
  end

  describe "current_actor/1 and authenticated?/1" do
    test "reads the signed session or returns nil" do
      anonymous = build_conn()
      assert AuthGuard.current_actor(anonymous) == nil
      refute AuthGuard.authenticated?(anonymous)

      conn = authenticated_conn("alice", ["user"])
      assert AuthGuard.current_actor(conn) == %{subject: "alice", roles: ["user"]}
      assert AuthGuard.authenticated?(conn)
    end
  end

  describe "require_authenticated/2" do
    test "halts anonymous requests with 401 JSON" do
      conn = AuthGuard.require_authenticated(json_conn(), [])

      assert conn.halted
      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "unauthorized"}
    end

    test "assigns the actor and continues for authenticated requests" do
      conn = AuthGuard.require_authenticated(authenticated_conn("alice", ["user"]), [])

      refute conn.halted
      assert conn.assigns.actor == %{subject: "alice", roles: ["user"]}
    end
  end

  describe "require_role/2" do
    test "answers 401 for anonymous and 403 for a missing role" do
      anonymous = AuthGuard.require_role(json_conn(), "admin")

      assert anonymous.halted
      assert anonymous.status == 401
      assert json_response(anonymous, 401) == %{"error" => "unauthorized"}

      forbidden = AuthGuard.require_role(authenticated_conn("alice", ["user"]), "admin")

      assert forbidden.halted
      assert forbidden.status == 403
      assert json_response(forbidden, 403) == %{"error" => "forbidden"}
    end

    test "assigns the actor when the role matches directly or from a list" do
      conn = authenticated_conn("admin", ["admin", "user"])

      allowed = AuthGuard.require_role(conn, :admin)
      refute allowed.halted
      assert allowed.assigns.actor == %{subject: "admin", roles: ["admin", "user"]}

      listed = AuthGuard.require_role(conn, ["user", "admin"])
      refute listed.halted
      assert listed.assigns.actor == %{subject: "admin", roles: ["admin", "user"]}
    end
  end

  describe "call/2" do
    test "dispatches the guard settings and supports init/1" do
      anonymous = json_conn()

      assert AuthGuard.call(anonymous, :require_authenticated).status == 401
      assert AuthGuard.call(anonymous, {:require_role, "admin"}).status == 401
      assert AuthGuard.call(anonymous, "admin").status == 401
      assert AuthGuard.call(anonymous, role: "admin").status == 401
      assert AuthGuard.init(:require_authenticated) == :require_authenticated
    end
  end

  describe "role_allowed?/2" do
    test "compares role names and accepts lists" do
      assert AuthGuard.role_allowed?(["user"], "user")
      assert AuthGuard.role_allowed?(["user"], :user)
      refute AuthGuard.role_allowed?(["user"], "admin")
      assert AuthGuard.role_allowed?(["user"], ["admin", "user"])
      refute AuthGuard.role_allowed?(["user"], ["admin"])
      refute AuthGuard.role_allowed?(["user"], 42)
    end
  end

  describe "on_mount/4" do
    test "redirects anonymous LiveView connections to /auth/login" do
      socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}}}

      assert {:halt, halted} =
               AuthGuard.on_mount(:require_authenticated, %{}, %{}, socket)

      assert halted.redirected == {:redirect, %{to: "/auth/login", status: 302}}
    end

    test "continues and assigns the actor for an authenticated session" do
      socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}}}
      session = %{"subject" => "alice", "roles" => ["user"]}

      assert {:cont, connected} =
               AuthGuard.on_mount(:require_authenticated, %{}, session, socket)

      assert connected.assigns.actor == %{subject: "alice", roles: ["user"]}
    end

    test "require_role redirects when the role is missing and continues when present" do
      socket = %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}}}
      session = %{"subject" => "alice", "roles" => ["user"]}

      assert {:halt, halted} =
               AuthGuard.on_mount({:require_role, "admin"}, %{}, session, socket)

      assert halted.redirected == {:redirect, %{to: "/auth/login", status: 302}}

      assert {:cont, allowed} =
               AuthGuard.on_mount({:require_role, "user"}, %{}, session, socket)

      assert allowed.assigns.actor == %{subject: "alice", roles: ["user"]}

      assert {:halt, anonymous_halted} =
               AuthGuard.on_mount({:require_role, "user"}, %{}, %{}, socket)

      assert anonymous_halted.redirected == {:redirect, %{to: "/auth/login", status: 302}}
    end
  end
end
