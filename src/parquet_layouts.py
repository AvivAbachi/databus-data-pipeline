RIDE = "operator_ref, line_ref, data_frame_ref, dated_vehicle_journey_ref"
TIME = "recorded_at_time"
SIRI_HOUR_ORDER = f"date_trunc('hour', {TIME} AT TIME ZONE 'UTC'), {RIDE}, {TIME}"
