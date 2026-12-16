# Historical User Profile Aggregation for Multi-Sport Telemetry

Garmin's ActivityMonitor API only reports daily totals for steps and calories, omitting sport-specific historical mileage needed by endurance athletes. We query and aggregate historical activity sessions directly from UserProfile.getUserActivityHistory() with a 5-minute memory cache. This provides accurate weekly and rolling 7-day distance totals without incurring battery drain from continuous background history queries.
