defmodule MicroBankSupervisor do
  use Supervisor

  def start_link(_) do
    Supervisor.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  @impl true
  def init(:ok) do
    children = [            # Lista de procesos hijo que el Supervisor gestionará
      {MicroBank, []}
    ]

    Supervisor.init(children, strategy: :one_for_one) # Estrategia de supervisión: si un proceso falla se reinicia ESE proceso
  end
end



# Supervisores: procesos que gestionan otros procesos y si alguno de ellos falla se reinicia
# Implementar el comportamiento de un Supervisor proporciona funcionalidades para iniciar, detener y gestionar procesos hijo
