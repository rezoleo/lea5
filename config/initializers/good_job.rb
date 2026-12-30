# frozen_string_literal: true

Rails.application.configure do
  # Jobs run in the web process
  config.good_job.execution_mode = :async
  config.good_job.threads = 2
  config.good_job.dequeue_query_sort = :scheduled_at
  config.good_job.enable_cron = Rails.env.production?
  config.good_job.cron = {
    sync_accounts: { cron: '0 */3 * * *', class: 'SyncAccountsJob' }
  }
end
