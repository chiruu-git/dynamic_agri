-- Save the estimate used when a transport request is created or repriced.
ALTER TABLE transport_requests ADD COLUMN IF NOT EXISTS route_estimate JSONB;
