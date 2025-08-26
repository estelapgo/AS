defmodule MicroBank do
  use GenServer           # Para que tenga el comportamiento de un GenServer

  def start_link(_) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)  # Inicia el servidor
  end

  def stop do
    GenServer.stop(__MODULE__)
  end

  def deposit(who, amount) do
    GenServer.call(__MODULE__, {:deposit, who, amount})      # A quién lo deposito, la cantidad
  end

  def ask(who) do
    GenServer.call(__MODULE__, {:ask, who})                  # Consultar saldo de la cuenta
  end

  def withdraw(who, amount) do
    GenServer.call(__MODULE__, {:withdraw, who, amount})     # Envía una solicitud para retirar cierta cantidad de un usuario
  end

  @impl true
  def init(_) do
    {:ok, %{}}
  end

  @impl true
  def handle_call({:deposit, who, amount}, _from, state) do
    new_balance = Map.get(state, who, 0) + amount            # Recogemos el dinero en cuenta del usuario y le sumamos la nueva cantidad
    {:reply, :ok, Map.put(state, who, new_balance)}
  end

  @impl true
  def handle_call({:ask, who}, _from, state) do
    case Map.get(state, who) do
      nil -> {:reply, {:error, :account_not_found}, state}
      balance -> {:reply, balance, state}
    end
  end
  @impl true

  def handle_call({:withdraw, who, amount}, _from, state) do
    balance = Map.get(state, who, 0)

    if balance >= amount do                                  # Si el dinero que tengo en cuenta es mayor del que quiero retirar
      new_balance = balance - amount                         # Calculo el nuevo valor que tendrá la cuenta
      {:reply, :ok, Map.put(state, who, new_balance)}
    else
      {:reply, {:error, :insufficient_funds}, state}         # Si no, devuelvo un error, ya que no hay suficientes fondos
    end
  end
end
