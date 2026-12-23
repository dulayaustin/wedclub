# frozen_string_literal: true

module StructuredData
  module_function

  def home(base_url:, description:)
    [
      website(base_url),
      organization(base_url),
      software_application(name: Wedclub::APP_NAME, url: "#{base_url}/", description: description)
    ]
  end

  def feature(feature_page, base_url:)
    [
      software_application(
        name: "#{Wedclub::APP_NAME} #{feature_page.name}",
        url: "#{base_url}#{feature_page.path}",
        description: feature_page.meta_description
      ),
      breadcrumbs(base_url, feature_page)
    ]
  end

  def website(base_url)
    {
      "@context" => "https://schema.org",
      "@type" => "WebSite",
      "name" => Wedclub::APP_NAME,
      "url" => "#{base_url}/",
      "inLanguage" => "en-PH"
    }
  end

  def organization(base_url)
    {
      "@context" => "https://schema.org",
      "@type" => "Organization",
      "name" => Wedclub::APP_NAME,
      "url" => "#{base_url}/",
      "logo" => "#{base_url}/wedclub-logo.png"
    }
  end

  def software_application(name:, url:, description:)
    {
      "@context" => "https://schema.org",
      "@type" => "SoftwareApplication",
      "name" => name,
      "url" => url,
      "description" => description,
      "applicationCategory" => "LifestyleApplication",
      "operatingSystem" => "Web",
      "inLanguage" => "en-PH",
      "areaServed" => { "@type" => "Country", "name" => "Philippines" },
      "offers" => { "@type" => "Offer", "price" => "0", "priceCurrency" => "PHP" }
    }
  end

  def breadcrumbs(base_url, feature_page)
    {
      "@context" => "https://schema.org",
      "@type" => "BreadcrumbList",
      "itemListElement" => [
        { "@type" => "ListItem", "position" => 1, "name" => Wedclub::APP_NAME, "item" => "#{base_url}/" },
        { "@type" => "ListItem", "position" => 2, "name" => feature_page.name, "item" => "#{base_url}#{feature_page.path}" }
      ]
    }
  end
end
