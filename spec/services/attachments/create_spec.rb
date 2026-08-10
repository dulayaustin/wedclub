require "rails_helper"

RSpec.describe Attachments::Create do
  let(:event_venue) { create(:event_venue, :booked) }

  def upload(filename = "contract.png")
    Rack::Test::UploadedFile.new(StringIO.new("fake-bytes"), "image/png", original_filename: filename)
  end

  def attach_existing(count)
    count.times do |index|
      event_venue.contracts.attach(io: StringIO.new("bytes"), filename: "existing-#{index}.png", content_type: "image/png")
    end
  end

  def create_contracts(files)
    described_class.new(payable: event_venue, attachment_name: :contracts, files: files).call
  end

  it "attaches when the record is under the limit" do
    result = create_contracts([ upload("a.png"), upload("b.png") ])

    expect(result).to be_success
    expect(result.error).to be_nil
    expect(event_venue.reload.contracts.count).to eq(2)
  end

  it "allows a batch that lands exactly on the limit" do
    attach_existing(3)

    result = create_contracts([ upload("d.png"), upload("e.png") ])

    expect(result).to be_success
    expect(event_venue.reload.contracts.count).to eq(Payable::MAX_ATTACHMENTS)
  end

  it "rejects an upload when the record is already at the limit" do
    attach_existing(Payable::MAX_ATTACHMENTS)

    expect { create_contracts([ upload("sixth.png") ]) }
      .not_to change { event_venue.reload.contracts.count }

    result = create_contracts([ upload("sixth.png") ])

    expect(result).not_to be_success
    expect(result.error).to eq("You can upload up to 5 files. Remove one before uploading another.")
  end

  it "rejects a batch that would overflow the remaining slots" do
    attach_existing(3)

    result = create_contracts([ upload("d.png"), upload("e.png"), upload("f.png") ])

    expect(result).not_to be_success
    expect(result.error).to eq("You can upload up to 5 files. You can add 2 more files.")
    expect(event_venue.reload.contracts.count).to eq(3)
  end

  it "reports the singular remaining slot" do
    attach_existing(4)

    result = create_contracts([ upload("e.png"), upload("f.png") ])

    expect(result.error).to eq("You can upload up to 5 files. You can add 1 more file.")
  end

  it "counts each collection separately" do
    attach_existing(Payable::MAX_ATTACHMENTS)

    result = described_class.new(payable: event_venue, attachment_name: :packages, files: [ upload("p.png") ]).call

    expect(result).to be_success
    expect(event_venue.reload.packages.count).to eq(1)
  end

  it "rejects an empty file list" do
    result = create_contracts([ "" ])

    expect(result).not_to be_success
    expect(result.error).to eq("Please choose a file to upload.")
    expect(event_venue.reload.contracts).not_to be_attached
  end
end
