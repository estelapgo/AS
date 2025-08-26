defmodule Criba do

  def primos(n) do
    parent = self()
    first_prime = spawn(fn -> bucle_primo(2, [], parent) end)  # Creamos el proceso para el 2

    generate_numbers(3, n, first_prime)# Generar los números del 3 hasta n enviándolos al primer proceso primo

    send(first_prime, :done)# Informar que ya se procesaron todos los números

    receive_primes([2])  # Empezamos la lista con 2
  end

  defp generate_numbers(current, max, first_prime) when current <= max do
    send(first_prime, {:check, current, self()})
    generate_numbers(current + 1, max, first_prime)
  end

  defp generate_numbers(_current, _max, _first_prime), do: :done

  defp bucle_primo(prime, next_prime, parent) do
    receive do
      {:check, number, from} ->
        if rem(number, prime) == 0 do # Si no es primo sigo
          bucle_primo(prime, next_prime, parent)
        else
          case next_prime do
            [] ->
              new_prime = spawn(fn -> bucle_primo(number, [], parent) end)# Generar un proceso para el nuevo primo

              send(parent, {:new_prime, number})# Informar al proceso padre del nuevo primo encontrado

              bucle_primo(prime, new_prime, parent)# Añadimos el nuevo primo como el primo que sigue al actual

            pid when is_pid(pid) ->
              send(pid, {:check, number, from})# Pasar el número al siguiente proceso primo
              bucle_primo(prime, next_prime, parent)
          end
        end

      :done ->
        # Propagar el mensaje de finalización a los procesos hijos
        case next_prime do
          [] ->
            send(parent, :finished)# Si no hay más procesos notificamos al proceso principal
          pid when is_pid(pid) ->
            send(pid, :done)# Mandar el mensaje de finalización al siguiente primo
        end
    end
  end

  # Función para recibir los primos en el proceso principal y devolver la lista final
  defp receive_primes(primes) do
    receive do
      {:new_prime, prime} ->
        # Continuar recibiendo los nuevos primos
        receive_primes(primes ++ [prime])

      :finished ->
        # Una vez que se recibe el mensaje de finalización, devolvemos la lista completa
        primes
    end
  end
end

# Llamada para generar y devolver los primos hasta 30
# primos = PrimeProcess.start(30)
# Imprimir por pantalla
# IO.inspect(primos)
