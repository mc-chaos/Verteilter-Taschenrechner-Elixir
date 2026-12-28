defmodule Backend.Repo do
  @moduledoc "Ecto repository for the backend PostgreSQL store."

  use Ecto.Repo,
    otp_app: :backend,
    adapter: Ecto.Adapters.Postgres
end
