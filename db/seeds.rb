def add_missing_2026_drivers
  # Ensure Cadillac team exists (new for 2026)
  cadillac = Team.find_or_create_by!(external_id: "cadillac") do |t|
    t.name = "Cadillac"
    t.color = "#007934"
  end

  missing_drivers = {
    "colapinto" => { name: "Franco Colapinto", code: "COL", number: 43, team: "alpine" },
    "lindblad" => { name: "Arvid Lindblad", code: "LIN", number: 45, team: "rb" },
    "hadjar" => { name: "Isack Hadjar", code: "HAD", number: 6, team: "red_bull" },
    "antonelli" => { name: "Kimi Antonelli", code: "ANT", number: 12, team: "mercedes" },
    "bortoleto" => { name: "Gabriel Bortoleto", code: "BOR", number: 5, team: "audi" },
    "bearman" => { name: "Oliver Bearman", code: "BEA", number: 87, team: "haas" },
    "bottas" => { name: "Valtteri Bottas", code: "BOT", number: 77, team: "cadillac" },
    "perez" => { name: "Sergio Perez", code: "PER", number: 11, team: "cadillac" }
  }

  missing_drivers.each do |external_id, attrs|
    team = Team.find_by(external_id: attrs[:team])
    driver = Driver.find_or_initialize_by(external_id: external_id)
    driver.assign_attributes(
      name: attrs[:name],
      code: attrs[:code],
      number: attrs[:number],
      team: team
    )
    if driver.new_record?
      driver.save!
      puts "  Added missing driver: #{attrs[:name]}"
    elsif driver.changed?
      driver.save!
      puts "  Updated driver: #{attrs[:name]}"
    end
  end

  # Remove drivers not on 2026 grid
  removed = %w[doohan tsunoda jak_crawford]
  Driver.where(external_id: removed).find_each do |d|
    puts "  Removed driver no longer on grid: #{d.name}"
    d.destroy
  end

  # Clean up duplicate Arvid Lindblad (old external_id was arvid_lindblad, now lindblad)
  if Driver.exists?(external_id: "arvid_lindblad") && Driver.exists?(external_id: "lindblad")
    Driver.find_by(external_id: "arvid_lindblad")&.destroy
    puts "  Removed duplicate Arvid Lindblad entry"
  elsif Driver.exists?(external_id: "arvid_lindblad")
    # Rename old entry to new external_id
    Driver.find_by(external_id: "arvid_lindblad")&.update!(external_id: "lindblad")
    puts "  Renamed arvid_lindblad to lindblad"
  end
end

# Create admin user if none exists
admin = User.find_or_create_by!(email_address: "brad@schoolai.com") do |u|
  u.name = "Brad"
  u.password = "changeme123"
  u.admin = true
  u.onboarding_completed = true
end

if admin.previously_new_record?
  puts "Admin user created: #{admin.email_address} (change password after first login!)"
else
  puts "Admin user already exists: #{admin.email_address}"
end

# Create invite codes for friends
%w[FULLSEND2026 FULLSEND F1FRIENDS].each do |code|
  ic = InviteCode.find_or_initialize_by(code: code)
  ic.max_uses = 100
  ic.save!
  puts "Invite code: #{ic.code} (uses: #{ic.uses_count}/#{ic.max_uses})"
end

# Sync F1 data
puts "Syncing F1 data for #{Time.current.year}..."
begin
  service = F1SyncService.new
  service.sync_all(Time.current.year)

  # Add any missing drivers for 2026 grid
  add_missing_2026_drivers

  puts "F1 data synced successfully!"
  puts "  - Seasons: #{Season.count}"
  puts "  - Teams: #{Team.count}"
  puts "  - Drivers: #{Driver.count}"
  puts "  - Races: #{Race.count}"
rescue => e
  puts "Warning: F1 data sync failed: #{e.message}"
  puts "You can manually sync later from the admin panel."
end

