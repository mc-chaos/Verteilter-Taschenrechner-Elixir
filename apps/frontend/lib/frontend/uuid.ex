defmodule Frontend.UUID do
  @moduledoc "Generates UUIDv4 correlation IDs without pulling in Ecto."

  @doc "Returns a random lowercase UUIDv4 string."
  @spec generate() :: String.t()
  def generate do
    <<a::32, b::16, _version::4, c::12, _variant::2, d::62>> = :crypto.strong_rand_bytes(16)

    binary = <<a::32, b::16, 4::4, c::12, 2::2, d::62>>

    <<p1::binary-size(4), p2::binary-size(2), p3::binary-size(2), p4::binary-size(2),
      p5::binary-size(6)>> = binary

    Enum.join(
      [p1, p2, p3, p4, p5]
      |> Enum.map(&Base.encode16(&1, case: :lower)),
      "-"
    )
  end
end
