defmodule Gestor do

   def start(initial_resources) do
    #  nombre global
    pid = spawn(__MODULE__, :loop, [%{available: initial_resources, assigned: %{}}])

    # Registramos el proceso globalmente
    :global.register_name(:gestor, pid)

    {:ok, pid}
  end

  def alloc() do
    send(:global.whereis_name(:gestor), {:alloc, self()})
    receive do
      {:ok, resource} -> {:ok, resource}
      {:error, reason} -> {:error, reason}
    end
  end

  def release(resource) do
    send(:global.whereis_name(:gestor), {:release, self(), resource})
    receive do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  def avail() do

    send(:global.whereis_name(:gestor), {:avail, self()})
    receive do
      {:available, count} -> count
    end
  end

  ##bucle del proceso gestor
  def loop(state) do
    receive do
      {:alloc, from} ->
        case state.available do
          [resource | remaining] ->
            new_assigned = Map.update(state.assigned, from, [resource], fn resources -> [resource | resources] end)
            new_state = %{state | available: remaining, assigned: new_assigned}
            send(from, {:ok, resource})
            loop(new_state)

          [] ->
            send(from, {:error, :sin_recursos})
            loop(state)
        end

      {:release, from, resource} ->
        case Map.get(state.assigned, from) do
          nil ->
            send(from, {:error, :recurso_no_reservado})
            loop(state)

          resources ->
            if Enum.member?(resources, resource) do
              new_resources = List.delete(resources, resource)
              new_available = [resource | state.available]

              new_assigned = if new_resources == [] do
                Map.delete(state.assigned, from)
              else
                Map.put(state.assigned, from, new_resources)
              end

              new_state = %{state | available: new_available, assigned: new_assigned}
              send(from, :ok)
              loop(new_state)
            else
              send(from, {:error, :recurso_no_reservado})
              loop(state)
            end
        end

      {:avail, from} ->
        send(from, {:available, length(state.available)})
        loop(state)
    end
  end
end

defmodule Cliente do

  def alloc() do
    case Gestor.alloc() do
      {:ok, resource} ->
        IO.puts("Recurso asignado: #{inspect(resource)}")
        {:ok, resource}

      {:error, reason} ->
        IO.puts("Error al asignar recurso: #{inspect(reason)}")
        {:error, reason}
    end
  end

  def release(resource) do
    case Gestor.release(resource) do
      :ok ->
        IO.puts("Recurso liberado: #{inspect(resource)}")
        :ok

      {:error, reason} ->
        IO.puts("Error al liberar recurso: #{inspect(reason)}")
        {:error, reason}
    end
  end

  def avail() do
    available = Gestor.avail()
    IO.puts("Recursos disponibles: #{available}")
    available
  end
end
