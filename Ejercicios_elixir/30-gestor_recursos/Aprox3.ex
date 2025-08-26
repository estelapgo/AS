defmodule Gestor do
  def start(initial_resources) do
    # Iniciamos el proceso gestor con los recursos iniciales
    pid = spawn(_MODULE_, :loop, [%{available: initial_resources, assigned: %{}}])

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

  # bucle del proceso gestor
  def loop(state) do
    receive do
      {:alloc, from} ->
        case state.available do
          [resource | remaining] ->
            # Monitorizamos el proceso cliente
            monitor_ref = Process.monitor(from)

            new_assigned = Map.update(state.assigned, from, [resource], fn resources -> [resource | resources] end)
            new_state = %{state | available: remaining, assigned: new_assigned}

            send(from, {:ok, resource})
            loop(Map.put(new_state, monitor_ref, from))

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

              new_assigned =
                if new_resources == [] do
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

      {:DOWN, monitor_ref, :process, _pid, _reason} ->
        # Detectamos cuando un proceso cliente falla
        from = Map.get(state, monitor_ref)

        # Recuperamos los recursos asignados a ese proceso
        case Map.get(state.assigned, from) do
          nil ->
            # Mensaje de cliente caído sin recursos asignados
            IO.puts("Cliente #{inspect(from)} ha caído, pero no tenía recursos asignados.")

            # Eliminamos la referencia del monitor del estado
            new_state = Map.delete(state, monitor_ref)
            loop(new_state)

          resources ->
            # Devolvemos los recursos a la lista de disponibles
            new_available = resources ++ state.available
            new_assigned = Map.delete(state.assigned, from)
            new_state = %{state | available: new_available, assigned: new_assigned}

            # Mensaje de advertencia que indica la recuperación de recursos
            IO.puts("""
            \n
            ⚠️ Cliente #{inspect(from)} ha caído.
            Recursos recuperados: #{inspect(resources)}.
            """)

            # Eliminamos la referencia del monitor del estado
            loop(Map.delete(new_state, monitor_ref))
        end
    end
  end
end
