# Polymarket namespace root file.
# Keeps the module definition in one place so every service file
# in this directory can open it safely without re-defining it.
module Polymarket
  # Raised when an API response is not 2xx.
  class ApiError < StandardError; end
end
