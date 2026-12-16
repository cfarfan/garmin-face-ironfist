# Universal Complication Slot Architecture

Garmin's factory Iron Grit watch face severely restricts which complication metrics can appear in specific subdials, preventing athletes and users from displaying their preferred metrics or custom telemetry. We decoupled all six dial positions into universal complication slots powered by a unified metric provider. This allows any slot to display any supported metric or launch any native glance without hardcoding metric-to-position bindings.
