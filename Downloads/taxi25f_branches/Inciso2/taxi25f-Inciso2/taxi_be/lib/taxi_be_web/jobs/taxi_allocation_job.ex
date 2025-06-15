defmodule TaxiBeWeb.TaxiAllocationJob do
  use GenServer
  require Logger

  # 1.5 minutos en milisegundos para el timeout del grupo.
  # 90_000 = 90 segundos = 1.5 minutos
  # 10_000 = 10 segundos ***para pruebas***
  @timeout_duration 90_000

  def start_link(request, name) do
    GenServer.start_link(__MODULE__, request, name: name)
  end

  def init(request) do
    state = %{
      request: request,
      # Guardará la lista de los 3 conductores notificados.
      notified_drivers: [],
      # Guardará la referencia al temporizador global.
      timer: nil,
      # Controla si el viaje ya ha sido aceptado para evitar dobles asignaciones.
      trip_accepted: false
    }
    # Inicia el proceso.
    Process.send(self(), :start_batch_allocation, [])
    {:ok, state}
  end

  #======================================================================
  # Lógica Principal del Proceso
  #======================================================================

  # El proceso comienza aquí.
  def handle_info(:start_batch_allocation, state) do
    Logger.info("Starting BATCH allocation process...")
    %{request: request} = state

    # Seleccionamos un grupo de 3 conductores.
    driver_batch = find_candidate_taxis(request) |> Enum.take(3)

    if Enum.count(driver_batch) < 3 do
      Logger.warn("Not enough drivers available to form a full batch.")
    end

    # Notificamos al grupo de conductores.
    notify_driver_batch(driver_batch, request)

    # Iniciamos el temporizador global para el grupo.
    timer = Process.send_after(self(), :timeout, @timeout_duration)

    # Actualizamos el estado con los conductores notificados y el temporizador.
    new_state = %{state | notified_drivers: driver_batch, timer: timer}
    {:noreply, new_state}
  end

  # Se ejecuta si NINGÚN conductor acepta antes del timeout.
  def handle_info(:timeout, state) do
    # Solo actúa si el viaje no ha sido aceptado aún.
    if !state.trip_accepted do
      Logger.info("Timeout reached. No driver accepted the ride.")
      %{request: %{"username" => customer}, notified_drivers: drivers} = state

      # Notifica al cliente que no se encontró conductor.
      TaxiBeWeb.Endpoint.broadcast("customer:" <> customer, "booking_request", %{
        msg: "Lo sentimos, no fue posible encontrar un conductor en este momento."
      })

      # Notifica a todo el grupo que la solicitud expiró.
      for driver <- drivers do
        TaxiBeWeb.Endpoint.broadcast("driver:" <> driver.nickname, "booking_cancelled_timeout", %{
          msg: "La solicitud de viaje ha expirado."
        })
      end
    end

    # El trabajo del proceso ha terminado.
    {:noreply, state}
  end

  # Se ejecuta cuando un conductor ACEPTA.
  def handle_cast({:process_accept, msg}, state) do
    # Usamos una estructura "cond" para asegurarnos de que solo el primer aceptado gane.
    cond do
      state.trip_accepted ->
        # Si el viaje ya fue aceptado, ignoramos esta aceptación tardía.
        Logger.warn("Received a late acceptance after trip was already assigned. Ignoring.")
        {:noreply, state}

      true ->
        # Este es el primer conductor en aceptar.
        Process.cancel_timer(state.timer) # ¡Cancelamos el temporizador!

        %{
          request: %{"username" => customer_username},
          notified_drivers: all_notified
        } = state
        %{"username" => accepting_driver_nickname} = msg

        Logger.info("#{accepting_driver_nickname} accepted the ride for #{customer_username}. Notifying all parties.")

        # Notifica al cliente
        TaxiBeWeb.Endpoint.broadcast("customer:" <> customer_username, "booking_request", %{
          msg: "#{accepting_driver_nickname} ha aceptado tu viaje. ¡Está en camino!"
        })

        # Notifica a los otros conductores que perdieron la "subasta"
        other_drivers = Enum.filter(all_notified, fn d -> d.nickname != accepting_driver_nickname end)
        for driver <- other_drivers do
          TaxiBeWeb.Endpoint.broadcast("driver:" <> driver.nickname, "booking_taken", %{
            msg: "El viaje ya fue aceptado por otro conductor."
          })
        end

        # Marcamos el viaje como aceptado y actualizamos el estado.
        {:noreply, %{state | trip_accepted: true}}
    end
  end

  # Se ejecuta si un conductor RECHAZA. No hacemos nada, solo esperamos.
  def handle_cast({:process_reject, msg}, state) do
    %{"username" => driver} = msg
    Logger.info("#{driver} rejected the ride. Waiting for other drivers or timeout.")
    {:noreply, state}
  end

  #======================================================================
  # Funciones Auxiliares
  #======================================================================

  defp notify_driver_batch(drivers, request) do
    %{"booking_id" => booking_id, "pickup_address" => pickup, "dropoff_address" => dropoff} = request

    for driver <- drivers do
      Logger.debug("Notifying driver in batch: #{driver.nickname}")
      TaxiBeWeb.Endpoint.broadcast(
        "driver:" <> driver.nickname,
        "booking_request",
        %{msg: "Viaje de '#{pickup}' a '#{dropoff}'", bookingId: booking_id}
      )
    end
  end

  def find_candidate_taxis(_request) do
    [
      %{nickname: "frodo", latitude: 19.0319783, longitude: -98.2349368},
      %{nickname: "pippin", latitude: 19.0061167, longitude: -98.2697737},
      %{nickname: "samwise", latitude: 19.0092933, longitude: -98.2473716}
      # Puedes añadir más conductores aquí para probar la selección de 3
    ]
    |> Enum.shuffle()
  end
end
