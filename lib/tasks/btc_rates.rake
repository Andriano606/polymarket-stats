namespace :btc_rates do
  desc "Bootstrap the BTC rate fetching job chain (enqueues FetchBtcRateJob once)"
  task start_job: :environment do
    pending = SolidQueue::Job.where(class_name: "FetchBtcRateJob", finished_at: nil).count

    if pending.positive?
      puts "FetchBtcRateJob already queued (#{pending} pending). Nothing to do."
    else
      FetchBtcRateJob.perform_later
      puts "FetchBtcRateJob enqueued. The job will self-schedule every 5 seconds."
    end
  end
end
