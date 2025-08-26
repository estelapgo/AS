
defmodule Prueba do
  #se evaluan las cosas en orden, tiene q ir antes el range(2)
  def range(n) when n > 2 do #firma range/1
    range(2, n)
  end

  defp range(n, n) do
    [n]
  end

  defp range(n, m) do #firma range/2
    [n | range(n+1, m) ]
  end

  def filtrar_multiplos(n, [h|t]) when rem(h, n) == 0 do
    filtrar_multiplos(n, t)
  end

  def filtrar_multiplos(n , [h|t]) do
    [ h | filtrar_multiplos(n, t) ]
  end

  def filtrar_multiplos(_n, []) do
    []
  end

  # list -> list
  def criba([h|t]) do
    [ h | criba(filtrar_multiplos(h,t))]
  end

  def criba([]) do
    []
  end

  def primos(n) do
    criba(range(n))
  end
end
