#!/usr/bin/env jruby
Dir.chdir(File.expand_path(__dir__))
ENV["RADIO_DIR"] = File.expand_path(File.dirname(__FILE__))

# Clear stale queue state before liquidsoap starts. Without this, a restart
# re-reads whatever the queue file still names: a stream capture replays from
# byte 0 and an already-played show airs again. Starting clean costs at most
# the remainder of an interrupted slot (background music until the next
# scheduled entry). The sidecar is cleared too, so the shim guard sees no
# duration evidence rather than a stale actual-end stamp. The storage root
# comes from config.json -- no path is hard-coded here.
begin
  require "json"
  storage = JSON.parse(File.read("config.json"))["storage"]
  queue_dir = File.join(storage, "queues")
  if File.directory?(queue_dir)
    cleared = []
    ["current_queue.txt", "current_queue.meta"].each do |name|
      path = File.join(queue_dir, name)
      if File.exist?(path)
        File.write(path, "")
        cleared << name
      end
    end
    puts "Cleared stale queue state: #{cleared.join(', ')}" unless cleared.empty?
  end
rescue LoadError, StandardError => e
  warn "WARNING: could not clear queue state before start: #{e.message}"
end

exec("liquidsoap", File.expand_path("station.liq"))
