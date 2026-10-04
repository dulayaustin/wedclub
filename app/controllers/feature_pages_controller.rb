# frozen_string_literal: true

class FeaturePagesController < ApplicationController
  include PublicSurface

  skip_before_action :authenticate_user!
  before_action :set_feature_page

  def show
    set_page_meta(
      title: @feature_page.title,
      description: @feature_page.meta_description,
      path: @feature_page.path,
      structured_data: StructuredData.feature(@feature_page, base_url: canonical_base_url)
    )
    render Views::FeaturePages::Show.new(feature_page: @feature_page)
  end

  private

  def set_feature_page
    @feature_page = FeaturePage.find_by_slug(params[:slug])
    head :not_found unless @feature_page
  end
end
