# Background job that fetches the current BTC/USD rate and stores it in the database.
#
# Scheduled via config/recurring.yml at "every 5 seconds" using SolidQueue's
# Fugit-based recurring task dispatcher. No self-scheduling required.
#
# Concurrency guard: limits_concurrency ensures only one instance runs at a time,
# preventing pile-up if a run takes longer than 5 seconds.
class FetchBtcRateJob < ApplicationJob
  queue_as :btc_rates

  # Allow only one concurrent execution; discard excess instead of blocking.
  limits_concurrency to: 1,
                     key: "fetch_btc_rate_singleton",
                     duration: 30.seconds,
                     on_conflict: :discard

  def perform
    StoreBtcRateService.new.call
  end
end
