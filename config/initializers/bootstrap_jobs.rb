# FetchBtcRateJob is scheduled via config/recurring.yml ("every 5 seconds").
# SolidQueue's recurring task dispatcher fires it automatically — no manual bootstrap needed.
#
# This file is kept as documentation of that design decision.
# To trigger a one-off run manually: bin/rails btc_rates:start_job
