xml.instruct! :xml, version: "1.0", encoding: "UTF-8"
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url do
    xml.loc "#{@base_url}/"
  end
  @feature_pages.each do |feature_page|
    xml.url do
      xml.loc "#{@base_url}#{feature_page.path}"
    end
  end
  [ contact_path, privacy_path, terms_path ].each do |page_path|
    xml.url do
      xml.loc "#{@base_url}#{page_path}"
    end
  end
end
