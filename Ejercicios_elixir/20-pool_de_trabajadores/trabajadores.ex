defmodule Trabajador do
  def iniciar() do
    # Función que inicia el proceso del trabajador
    spawn(__MODULE__, :loop, [])
  end

  def loop() do
    receive do
      {:trabajo, from, func} ->
        # Ejecuta la función proporcionada y envía el resultado de vuelta
        resultado = func.()
        send(from, {:resultado, self(), resultado})
        loop()

      :stop ->
        # Termina el proceso
        :ok
    end
  end
end

defmodule Manejador do
  def iniciar(trabajadores, trabajos, from) do
    spawn(__MODULE__, :loop, [trabajadores, trabajos, from])
  end

  def loop(trabajadores, trabajos, from) do
    if length(trabajos) > length(trabajadores) do
      # Calcula cuántos trabajos puede procesar cada lote
      lotes = Enum.chunk_every(trabajos, length(trabajadores))

      # Procesa cada lote secuencialmente
      resultados =
        Enum.flat_map(lotes, fn lote ->
          # Ajusta el número de trabajadores para el último lote
          trabajadores_disponibles = Enum.take(trabajadores, length(lote))
          distribuir_trabajos(trabajadores_disponibles, lote)
        end)

      # Envía los resultados acumulados
      send(from, {:resultados, resultados})

    else
      # Distribuir trabajos entre los trabajadores
      resultados = distribuir_trabajos(trabajadores, trabajos)
      send(from, {:resultados, resultados})
    end
  end

  # Esta función será la encargada de enviar los trabajos a los trabajadores
  defp distribuir_trabajos(trabajadores, trabajos) do
    trabajos_con_trabajadores = Enum.zip(trabajadores, trabajos)

    Enum.map(trabajos_con_trabajadores, fn {trabajador, trabajo} ->
      send(trabajador, {:trabajo, self(), trabajo})
    end)

    # Recibir los resultados de cada trabajador en el orden de los trabajos
    Enum.map(trabajadores, fn _ ->
      receive do
        {:resultado, _trabajador, resultado} -> resultado
      end
    end)
  end
end

defmodule Servidor do
  def iniciar(n_trabajadores) do
    # Iniciar el proceso del servidor y pasar el número de trabajadores
    spawn(__MODULE__, :loop, [n_trabajadores])
  end

  def loop(n_trabajadores) do
    # Crear n trabajadores al iniciar el servidor
    trabajadores = for _ <- 1..n_trabajadores, do: Trabajador.iniciar()

    # Continuar el bucle principal con la lista de trabajadores
    loop_trabajadores(trabajadores)
  end

  def loop_trabajadores(trabajadores) do
    receive do
      {:trabajos, from, trabajos} ->
        # Crea un proceso manejador y le envía los trabajos
        Manejador.iniciar(trabajadores, trabajos, from)
        loop_trabajadores(trabajadores)

      {:stop, from} ->
        # Enviar el mensaje :stop a todos los trabajadores y terminar
        Enum.each(trabajadores, fn trabajador -> send(trabajador, :stop) end)
        send(from, :ok)

      _ ->
        # En caso de recibir mensajes no esperados, seguir con el bucle
        loop_trabajadores(trabajadores)
    end
  end
end


# Iniciar el servidor con 3 trabajadores
pid_servidor = Servidor.iniciar(3)

# Enviar un lote de trabajos
trabajos = [
  fn -> 1 + 0 end,
  fn -> 2 + 0 end,
  fn -> 3 + 0 end,
  fn -> 4 + 0 end,
  fn -> 5 + 0 end,
  fn -> 6 + 0 end
]

trabajos2 = [
  fn -> 1 + 0 end,
  fn -> 2 + 0 end,
  fn -> 3 + 0 end
]

trabajos3 = [
  fn -> 1 + 0 end,
  fn -> 2 + 0 end,
  fn -> 3 + 0 end,
  fn -> 4 + 0 end,
  fn -> 5 + 0 end,
  fn -> 6 + 0 end,
  fn -> 7 + 0 end,
  fn -> 8 + 0 end,
  fn -> 9 + 0 end
]

send(pid_servidor, {:trabajos, self(), trabajos})
send(pid_servidor, {:trabajos, self(), trabajos2})
send(pid_servidor, {:trabajos, self(), trabajos3})
# Recibir los resultados
for _ <- 1..3 do
  receive do
    {:resultados, resultados} ->
      IO.puts("Resultados recibidos:")
      IO.inspect(resultados)

    {:error, :lote_demasiado_grande} ->
      IO.puts("Error: el lote es demasiado grande para los trabajadores disponibles.")
  after
    5000 -> # Timeout de 5 segundos para evitar bloquear indefinidamente
      IO.puts("No se recibieron mensajes en esta iteración.")
  end
end


# Detener el servidor y los trabajadores
send(pid_servidor, {:stop, self()})
receive do
  :ok -> IO.puts("Servidor detenido")
end
