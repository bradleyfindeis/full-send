class SyncRacesJob < ApplicationJob
  queue_as :default

  def perform(year = Time.current.year)
    F1SyncService.new.sync_races(year)
  end
end
