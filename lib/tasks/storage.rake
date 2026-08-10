namespace :storage do
  desc "Round-trip a file through the configured Active Storage service to verify credentials and permissions"
  task check: :environment do
    service = ActiveStorage::Blob.service
    contents = "wedclub storage check #{Time.current.iso8601}"
    ActiveStorage::Current.url_options = { host: "localhost", protocol: "https" }

    puts "Environment: #{Rails.env}"
    puts "Service:     #{service.name} (#{service.class.name.demodulize})"
    puts "Location:    #{service.try(:bucket)&.name || service.try(:root)}"
    puts

    blob = nil

    begin
      blob = ActiveStorage::Blob.create_and_upload!(
        io:           StringIO.new(contents),
        filename:     "storage-check.txt",
        content_type: "text/plain"
      )
      puts "upload    OK  key=#{blob.key}"

      raise "downloaded bytes do not match what was uploaded" unless blob.download == contents

      puts "download  OK  #{blob.byte_size} bytes"
      puts "exist     OK" if service.exist?(blob.key)
      puts "url       OK  #{blob.url(expires_in: 5.minutes).truncate(96)}"
    rescue => error
      puts
      warn "FAILED: #{error.class}: #{error.message}"
      exit 1
    ensure
      if blob
        blob.purge
        puts "purge     OK"
      end
    end

    puts
    puts "Storage is working."
  end

  desc "Copy blobs still stored on the local disk service into S3 and repoint them (idempotent)"
  task migrate_to_amazon: :environment do
    source = ActiveStorage::Blob.services.fetch(:local)
    destination = ActiveStorage::Blob.services.fetch(:amazon)

    pending = ActiveStorage::Blob.where(service_name: "local")
    total = pending.count
    puts "#{total} blob(s) on the local disk service."

    migrated = 0
    missing = 0
    failed = 0

    pending.find_each do |blob|
      unless source.exist?(blob.key)
        missing += 1
        warn "missing on disk, skipping: #{blob.key} (#{blob.filename})"
        next
      end

      unless destination.exist?(blob.key)
        source.open(blob.key, checksum: blob.checksum) do |file|
          destination.upload(
            blob.key,
            file,
            checksum:     blob.checksum,
            filename:     blob.filename,
            content_type: blob.content_type
          )
        end
      end

      blob.update_column(:service_name, "amazon")
      migrated += 1
      puts "migrated #{migrated}/#{total} #{blob.key} (#{blob.filename})"
    rescue => error
      failed += 1
      warn "FAILED #{blob.key} (#{blob.filename}): #{error.class}: #{error.message}"
    end

    puts
    puts "Migrated: #{migrated}  Missing on disk: #{missing}  Failed: #{failed}"
    puts "Disk copies are left in place; delete the wedclub_storage volume once you have verified S3." if migrated.positive?
    exit 1 if failed.positive?
  end
end
