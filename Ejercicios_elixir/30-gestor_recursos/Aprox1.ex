defmodule Gestor do
  ## API Pública

   # Inicia el gestor con una lista de recursos iniciales
   def start(initial_resources) do
    # Inicia el proceso y registra el gestor con el nombre `:gestor`
    pid = spawn(__MODULE__, :loop, [%{available: initial_resources, assigned: %{}}])
    Process.register(pid, :gestor)
    {:ok, pid}
  end

  # Solicitar un recurso
  def alloc() do
    send(:gestor, {:alloc, self()})
    receive do
      {:ok, resource} -> {:ok, resource}
      {:error, reason} -> {:error, reason}
    end
  end

  # Liberar un recurso
  def release(resource) do
    send(:gestor, {:release, self(), resource})
    receive do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  # Consultar la cantidad de recursos disponibles
  def avail() do
    send(:gestor, {:avail, self()})
    receive do
      {:available, count} -> count
    end
  end

  ## Implementación del bucle del proceso gestor
  def loop(state) do
    receive do
      {:alloc, from} ->
        case state.available do
          [resource | remaining] ->
            # Asigna el recurso y actualiza el estado
            new_assigned = Map.put(state.assigned, from, resource)
            new_state = %{state | available: remaining, assigned: new_assigned}
            send(from, {:ok, resource})
            loop(new_state)

          [] ->
            # No hay recursos disponibles
            send(from, {:error, :sin_recursos})
            loop(state)
        end

      {:release, from, resource} ->
        case Map.get(state.assigned, from) do
          ^resource ->
            # Libera el recurso y actualiza el estado
            new_available = [resource | state.available]
            new_assigned = Map.delete(state.assigned, from)
            new_state = %{state | available: new_available, assigned: new_assigned}
            send(from, :ok)
            loop(new_state)

          _ ->
            # El recurso no fue asignado a este proceso
            send(from, {:error, :recurso_no_reservado})
            loop(state)
        end

      {:avail, from} ->
        # Responde con el número de recursos disponibles
        send(from, {:available, length(state.available)})
        loop(state)
    end
  end
end
