defmodule MicroBankTest do
  use ExUnit.Case

  setup do
    {:ok, _pid} = MicroBank.start_link(nil)
    :ok
  end

  test "Deposit and ask" do                         # Depositor dinero y verifico el saldo
    MicroBank.deposit("Estela", 100)
    assert MicroBank.ask("Estela") == 100
  end

  test "Withdraw and ask" do
    MicroBank.deposit("Xoel", 200)                   # Deposito saldo, lo retiro y consulto el saldo
    MicroBank.withdraw("Xoel", 50)
    assert MicroBank.ask("Xoel") == 150
  end

  test "Withdraw insufficient funds" do             # Deposito saldo, intento quitar más dinero del que tengo, pregunto cuánto tengo y no debe haberlo quitado
    MicroBank.deposit("Nacho", 100)
    assert MicroBank.withdraw("Nacho", 200) == {:error, :insufficient_funds}
    assert MicroBank.ask("Nacho") == 100
  end

  test "Asks balance of a non-existing account" do  # Consulto el saldo de una cuenta no registrada
  assert MicroBank.ask("non_existing_user") == {:error, :account_not_found}
  end
end



defmodule MicroBankSupervisorTest do
  use ExUnit.Case
  alias MicroBankSupervisor

  test "Starts the MicroBank process" do
    {:ok, pid} = MicroBankSupervisor.start_link(nil)  # Inicio el proceso y miro que esté vivo
    assert Process.alive?(pid)

    assert :sys.get_status(MicroBank) != :undefined   # Verificar que el MicroBank está bajo el supervisor
  end

  test "Restarts MicroBank on crash" do
    {:ok, pid} = MicroBankSupervisor.start_link(nil)
    assert Process.alive?(pid)

    initial_pid = Process.whereis(MicroBank)  # Guardo el PID actual del proceso MicroBank

    MicroBank.stop()          # Detengo el proceso MicroBank intencionalmente


    Process.sleep(100)        # Espero a que le de tiempo a reiniciarse

    new_pid = Process.whereis(MicroBank)  # Obtengo el nuevo PID del proceso MicroBank

    assert new_pid != initial_pid  # Compruebo que son distintos

    assert :sys.get_status(MicroBank) != :undefined  # Verifico que el supervisor reinició el proceso MicroBank
  end
end
