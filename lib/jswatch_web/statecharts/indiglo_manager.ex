defmodule JswatchWeb.IndigloManager do
  use GenServer
  SnoozeActivated = :snooze_activated #Esto indica que el botón de snooze fue mantenido por dos segundos

  def init(ui) do
    :gproc.reg({:p, :l, :ui_event})
    {:ok, %{ui_pid: ui, st: IndigloOff, count: 0, timer1: nil}}
    {:ok, %{ui_pid: ui, st: IndigloOff, count: 0, timer1: nil, snooze_timer: nil}}
  end

  def handle_info(:"top-right-pressed", %{ui_pid: pid, st: IndigloOff} = state) do
    GenServer.cast(pid, :set_indiglo)
    {:noreply, %{state | st: IndigloOn}}
  end

  def handle_info(:"top-right-released", %{st: IndigloOn} = state) do
    timer = Process.send_after(self(), Waiting_IndigloOff, 2000)
    {:noreply, %{state | st: Waiting, timer1: timer}}
  end
  def handle_info(:"top-left-pressed", state) do
    :gproc.send({:p, :l, :ui_event}, :update_alarm)
    {:noreply, state}
  end

  def handle_info(Waiting_IndigloOff, %{ui_pid: pid, st: Waiting} = state) do
    GenServer.cast(pid, :unset_indiglo)
    {:noreply, %{state| st: IndigloOff}}
  end

  def handle_info(:start_alarm, %{ui_pid: pid, st: IndigloOff} = state) do
    Process.send_after(self(), AlarmOn_AlarmOff, 500)
    GenServer.cast(pid, :set_indiglo)
    {:noreply, %{state | count: 51, st: AlarmOn}}
  end

  def handle_info(:start_alarm, %{st: IndigloOn} = state) do
    Process.send_after(self(), AlarmOff_AlarmOn, 500)
    {:noreply, %{state | count: 51, st: AlarmOff}}
  end

  def handle_info(Waiting_IndigloOff, %{ui_pid: pid, st: Waiting, timer1: timer} = state) do
    if timer != nil do
      Process.cancel_timer(timer)
    end
    GenServer.cast(pid, :unset_indiglo)
    Process.send_after(self(), AlarmOff_AlarmOn, 500)

    {:noreply, %{state| count: 51, timer1: nil, st: AlarmOff}}
  end


  def handle_info(AlarmOn_AlarmOff, %{ui_pid: pid, count: count, st: AlarmOn} = state) do
    if count >= 1 do
      Process.send_after(self(), AlarmOff_AlarmOn, 500)
      GenServer.cast(pid, :unset_indiglo)
      {:noreply, %{state | count: count - 1, st: AlarmOff}}
    else
      GenServer.cast(pid, :unset_indiglo)
      {:noreply, %{state | count: 0, st: IndigloOff}}
    end

  end
  def handle_info(AlarmOff_AlarmOn, %{ui_pid: pid, count: count, st: AlarmOff} = state) do
    if count >= 1 do
      Process.send_after(self(), AlarmOn_AlarmOff, 500)
      GenServer.cast(pid, :set_indiglo)
      {:noreply, %{state | count: count - 1, st: AlarmOn}}
    else
      GenServer.cast(pid, :unset_indiglo)
      {:noreply, %{state | count: 0, st: IndigloOff}}
    end
  end

  def handle_info(:"bottom-right-pressed", %{st: AlarmOn} = state) do
    timer = Porcess.send_after(self(), SnoozeActivated, 2000) # Esto programa la activación de snooze durante dos segundos
    {:noreply, %{state | st: SnoozePressed, snooze_timer: timer}} # Cambia el estado a "SnoozePressed" con un timer activo
  end

  def handle_info(:"bottom-right-pressed", %{st: AlarmOff} = state) do
    timer = Porcess.send_after(self(), SnoozeActivated, 2000)
    {:noreply, %{state | st: SnoozePressed, snooze_timer: timer}}
  end

  def handle_info(:"bottom-right-released", %{st: SnoozePressed, snooze_timer: timer} = state) do
    if timer != nil do
      Process.cancel_timer(timer) # Cancela el estado de snooze
    end
    {:noreply, %{state | st: AlarmOn, snooze_timer: nil}} # Esto regresa al estado anterior
  end

  def handle_info(SnoozeActivated, %{ui_pid: pid, st: SnoozePressed} = state) do
    if state.snooze_timer != nil do
      Process.cancel_timer(state.snooze_timer)  # Cancela el timer si aún esta activo
    end

    GenServer.cast(pid, :unset_indiglo)  # Apaga Indiglo
    :gproc.send({:p, :l, :ui_event}, :update_alarm)

    {:noreply, %{state | st: IndigloOff, count: 0, snooze_timer: nil}}  # Vuelve al estado inicial de reposo
  end

  def handle_info(event, state) do
    IO.inspect(event)
    {:noreply, state}
  end
end
