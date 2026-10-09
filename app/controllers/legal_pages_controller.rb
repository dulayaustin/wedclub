# frozen_string_literal: true

class LegalPagesController < ApplicationController
  include PublicSurface

  skip_before_action :authenticate_user!

  def privacy
    set_page_meta(title: Views::LegalPages::Privacy::TITLE, description: Views::LegalPages::Privacy::DESCRIPTION, path: privacy_path)
    render Views::LegalPages::Privacy.new
  end

  def terms
    set_page_meta(title: Views::LegalPages::Terms::TITLE, description: Views::LegalPages::Terms::DESCRIPTION, path: terms_path)
    render Views::LegalPages::Terms.new
  end
end
