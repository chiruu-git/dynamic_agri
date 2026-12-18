-- Store cargo quantities down to one kilogram in tonnes.
ALTER TABLE transport_requests
  DROP CONSTRAINT IF EXISTS transport_requests_quantity_tonnes_check;
ALTER TABLE transport_requests
  ADD CONSTRAINT transport_requests_quantity_tonnes_check CHECK (quantity_tonnes >= 0.001);
