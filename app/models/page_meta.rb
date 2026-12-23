# frozen_string_literal: true

PageMeta = Data.define(:title, :description, :path, :indexable, :structured_data) do
  def self.private_page
    new(title: Wedclub::APP_NAME, description: nil, path: nil, indexable: false, structured_data: [])
  end

  def self.public_page(title:, description:, path:, structured_data: [])
    new(title: title, description: description, path: path, indexable: true, structured_data: structured_data)
  end

  def robots
    indexable ? "index,follow" : "noindex,nofollow"
  end
end
