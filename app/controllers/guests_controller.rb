class GuestsController < ApplicationController
  include TableSortable
  include GuestGroupRsvpSummaries

  RSVP_FILTERS = %w[all attending declined no_reply].freeze
  PLUS_ONE_RSVP_STATUSES = %w[attending declined].freeze
  STALE_EDIT_ALERT = "This guest changed while you were editing. Check the latest details and save again."
  GUEST_ATTRIBUTES = %i[
    first_name last_name email phone age_group guest_of guest_category_id guest_group_id
    allow_plus_one
  ].freeze

  sortable_table default: :position, direction: "asc", descending_first: [ :priority ] do
    {
      position:   Guest.arel_table[:position],
      created_at: Guest.arel_table[:created_at],
      first_name: Guest.arel_table[:first_name],
      last_name:  Guest.arel_table[:last_name],
      age_group:  Guest.arel_table[:age_group],
      guest_of:   Guest.arel_table[:guest_of],
      priority:   Guest.arel_table[:priority_level],
      category:   GuestCategory.arel_table[:name],
      tags:       Guest.first_entourage_tag_name
    }
  end

  before_action :require_account
  before_action :require_event
  before_action :require_full_access, only: [ :new, :edit, :create, :update, :destroy, :reorder ]
  before_action :set_guest, only: [ :edit, :update, :destroy ]
  before_action :set_guest_group, only: [ :group_members ]
  before_action :require_turbo_frame, only: [ :new, :edit, :page ]

  def index
    render Views::Guests::Index.new(
      page: paginate,
      categories: current_event.guest_categories,
      guest_groups: guest_groups,
      rsvp_tallies: rsvp_tallies,
      hidden_member_counts: hidden_member_counts,
      rsvp_filter: rsvp_filter,
      search_query: search_query,
      rsvp_counts: rsvp_counts,
      plus_one_counts: plus_one_counts,
      sort: current_sort,
      reorderable: reorderable?
    )
  end

  def new
    render_sheet_panel(frame_id: Views::Guests::Form.frame_id(Guest.new), content: form_view(Guest.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::Guests::Form.frame_id(@guest), content: form_view(@guest))
  end

  def create
    @guest = current_event.invited_guests.new(create_guest_params)

    if @guest.save
      respond_with_created(@guest)
    else
      respond_with_form_error(@guest, alert: "Could not add guest.")
    end
  end

  def update
    return respond_with_form_error(@guest, alert: STALE_EDIT_ALERT) if stale_edit?

    if @guest.update(update_guest_params)
      respond_with_updated(@guest)
    else
      respond_with_form_error(@guest, alert: "Could not update guest.")
    end
  end

  def destroy
    @guest.destroy
    respond_with_destroyed(@guest)
  end

  def page
    respond_with_page(paginate(cursor: page_params[:after], last_group_id: page_params[:last_group_id]))
  end

  def group_members
    respond_with_group_members(@guest_group, hidden_members_of(@guest_group))
  end

  def reorder
    result = Guests::Reorder.new(
      event:          current_event,
      guest_ids:      reorder_params,
      moved_guest_id: reorder_move_params[:moved_guest_id],
      guest_group_id: reorder_move_params[:guest_group_id]
    ).call

    if result.success?
      respond_with_reordered(released_leader: result.released_leader, affected_group_ids: result.affected_group_ids)
    else
      respond_with_reorder_error
    end
  end

  private

  def set_guest
    @guest = current_event.invited_guests.find_by(id: params[:id])
    redirect_to index_path, alert: "Guest not found." unless @guest
  end

  def set_guest_group
    @guest_group = current_event.guest_groups.find_by(id: params[:guest_group_id])
    return if @guest_group

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to index_path, alert: "Group not found." }
    end
  end

  def respond_with_created(guest)
    notice = "Guest added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Guests::EmptyRow.dom_id),
          prepend_view(continued_body_dom_id(guest.guest_group), row_view(guest)),
          *rsvp_summary_streams([ guest.guest_group_id ]),
          *rsvp_count_streams,
          toast_stream(notice)
        ]
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_updated(guest)
    notice = "Guest updated."
    return respond_with_priority_updated(guest) if priority_change?
    return respond_with_regrouped(guest, notice) if guest.saved_change_to_guest_group_id?

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Guests::Row.plus_one_dom_id(guest)),
          replace_view(Views::Guests::Row.dom_id(guest), row_view(guest)),
          *rsvp_summary_streams([ guest.guest_group_id ]),
          *rsvp_count_streams,
          toast_stream(notice)
        ]
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_regrouped(guest, notice)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Guests::Row.dom_id(guest)),
          turbo_stream.remove(Views::Guests::Row.plus_one_dom_id(guest)),
          prepend_view(continued_body_dom_id(guest.guest_group), row_view(guest)),
          *rsvp_summary_streams([ guest.guest_group_id_before_last_save, guest.guest_group_id ]),
          *rsvp_count_streams,
          toast_stream(notice)
        ]
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_destroyed(guest)
    notice = "Guest deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [
          turbo_stream.remove(Views::Guests::Row.dom_id(guest)),
          turbo_stream.remove(Views::Guests::Row.plus_one_dom_id(guest))
        ]
        if current_event.invited_guests.empty?
          streams << append_view(Views::Guests::Index.table_body_dom_id, Views::Guests::EmptyRow.new)
        end
        streams.concat(rsvp_summary_streams([ guest.guest_group_id ]))
        streams.concat(rsvp_count_streams)
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_priority_updated(guest)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: priority_streams(guest) }
      format.html { redirect_to index_path }
    end
  end

  def respond_with_page(page)
    respond_to do |format|
      format.turbo_stream do
        streams = page.continued_groups.map do |guest_group|
          append_view(continued_body_dom_id(guest_group), rows_view(page.guests_in(guest_group&.id)))
        end
        streams << append_view(Views::Guests::Index.table_dom_id, group_sections_view(page)) if page.new_groups.any?
        streams << next_page_stream(page)
        render turbo_stream: streams
      end
      format.html { redirect_to index_path }
    end
  end

  def respond_with_group_members(guest_group, guests)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          append_view(Views::GuestGroups::Section.body_dom_id(guest_group), rows_view(guests)),
          turbo_stream.remove(Views::GuestGroups::MoreMembers.dom_id(guest_group))
        ]
      end
      format.html { redirect_to index_path }
    end
  end

  def respond_with_reordered(released_leader:, affected_group_ids:)
    return head(:no_content) if affected_group_ids.empty?

    notice = "#{released_leader.full_name} is no longer a group leader." if released_leader

    respond_to do |format|
      format.turbo_stream do
        streams = rsvp_summary_streams(affected_group_ids)
        if released_leader
          streams << replace_view(Views::Guests::LeaderMarker.dom_id(released_leader), Views::Guests::LeaderMarker.new(guest: released_leader.reload))
          streams << toast_stream(notice)
        end
        render turbo_stream: streams
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_reorder_error = head(:unprocessable_content)

  def respond_with_form_error(guest, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Guests::Form.dom_id(guest), form_view(guest)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to index_path, alert: alert }
    end
  end

  def sheet_frame_fallback_path = index_path

  def priority_streams(guest)
    Views::Guests::Priority::PLACEMENTS.map do |placement|
      replace_view(
        Views::Guests::Priority.dom_id(guest, placement),
        Views::Guests::Priority.new(guest: guest, placement: placement)
      )
    end
  end

  def row_view(guest)
    Views::Guests::Row.new(guest: guest, reorderable: reorderable?)
  end

  def rows_view(guests)
    Views::Guests::Rows.new(guests: guests, reorderable: reorderable?)
  end

  def group_sections_view(page)
    Views::Guests::GroupSections.new(
      page:                 page,
      reorderable:          reorderable?,
      filtered:             filtered?,
      rsvp_tallies:         rsvp_tallies,
      hidden_member_counts: hidden_member_counts,
      query_params:         list_query_params
    )
  end

  def next_page_stream(page)
    return turbo_stream.remove(Views::Guests::NextPage.dom_id) unless page.next_page?

    replace_view(
      Views::Guests::NextPage.dom_id,
      Views::Guests::NextPage.new(page: page, query_params: list_query_params)
    )
  end

  def continued_body_dom_id(guest_group)
    return Views::Guests::Index.table_body_dom_id unless guest_group

    Views::GuestGroups::Section.body_dom_id(guest_group)
  end

  def form_view(guest)
    Views::Guests::Form.new(
      guest: guest,
      categories: current_event.guest_categories,
      guest_groups: guest_groups,
      sheet_mode: true,
      form_id: Views::Guests::Form.dom_id(guest),
      group_locked: group_locked?
    )
  end

  def group_locked? = params[:group_locked].present?

  def index_path
    guests_path(current_sort.to_query_params.merge(list_filter_params))
  end

  def guest_groups
    @guest_groups ||= current_event.guest_groups.order(:created_at, :id).to_a
  end

  def paginate(cursor: nil, last_group_id: nil)
    Guests::Paginate.new(
      guests:        listed_guests,
      ordering:      guest_ordering,
      guest_groups:  listed_guest_groups(last_group_id),
      cursor:        cursor,
      last_group_id: last_group_id
    ).call
  end

  def listed_guest_groups(last_group_id)
    return guest_groups unless filtered?

    listed = guest_groups_with(filtered_guests).or(current_event.guest_groups.where(id: last_group_id))
    listed = listed.or(guest_groups_matching_search) if search_query.present?
    listed.order(:created_at, :id).to_a
  end

  def guest_groups_matching_search
    matching = current_event.guest_groups.search_by_name(search_query)
    rsvp_filter == "all" ? matching : matching.merge(guest_groups_with(rsvp_filtered_guests))
  end

  def guest_groups_with(guests)
    current_event.guest_groups.where(id: guests.select(:guest_group_id))
  end

  def hidden_member_counts
    return {} unless filtered?

    @hidden_member_counts ||= hidden_members.group(:guest_group_id).count
  end

  def hidden_members_of(guest_group)
    hidden_members
      .where(guest_group: guest_group)
      .left_joins(:guest_category)
      .preload(:guest_category, :guest_group, :entourage_tags, :plus_one)
      .order(current_sort.clause, Guest.arel_table[:id].desc)
  end

  def hidden_members
    current_event.invited_guests.where.not(guest_group_id: nil).where.not(id: filtered_guests.select(:id))
  end

  def reorderable?
    !limited_access? && current_sort.default?
  end

  def listed_guests
    filtered_guests
      .left_joins(:guest_category, :guest_group)
      .preload(:guest_category, :guest_group, :entourage_tags, :plus_one)
  end

  def guest_ordering
    [
      GuestGroup.arel_table[:created_at].asc.nulls_first,
      GuestGroup.arel_table[:id].asc.nulls_first,
      current_sort.clause,
      Guest.arel_table[:id].desc
    ]
  end

  def filtered_guests
    search_query.present? ? rsvp_filtered_guests.search_by_name(search_query) : rsvp_filtered_guests
  end

  def rsvp_filtered_guests
    case rsvp_filter
    when "attending" then current_event.invited_guests.rsvp_attending
    when "declined"  then current_event.invited_guests.rsvp_declined
    when "no_reply"  then current_event.invited_guests.rsvp_no_reply
    else current_event.invited_guests
    end
  end

  def rsvp_filter
    @rsvp_filter ||= RSVP_FILTERS.include?(params[:rsvp]) ? params[:rsvp] : "all"
  end

  def rsvp_filter_params
    rsvp_filter == "all" ? {} : { rsvp: rsvp_filter }
  end

  def search_query
    @search_query ||= params[:q].to_s.squish
  end

  def search_params
    search_query.present? ? { q: search_query } : {}
  end

  def list_filter_params = rsvp_filter_params.merge(search_params)

  def list_query_params = current_sort.to_explicit_query_params.merge(list_filter_params)

  def filtered? = rsvp_filter != "all" || search_query.present?

  def rsvp_counts
    counts = current_event.invited_guests.group(:rsvp_status).count

    {
      "all" => counts.values.sum,
      "attending" => counts.fetch("attending", 0),
      "declined" => counts.fetch("declined", 0),
      "no_reply" => counts.fetch("no_reply", 0)
    }
  end

  def plus_one_counts
    @plus_one_counts ||= {
      "all" => current_event.invited_guests.where(allow_plus_one: true).count,
      "attending" => current_event.guests.plus_ones.rsvp_attending.count
    }
  end

  # Each count is replaced on its own so the active filter link keeps its styling —
  # an RSVP change carries no rsvp param to rebuild the bar from.
  def rsvp_count_streams
    rsvp_counts.to_a.product(Views::Guests::RsvpCount::PLACEMENTS).map do |(filter, count), placement|
      replace_view(
        Views::Guests::RsvpCount.dom_id(filter, placement),
        Views::Guests::RsvpCount.new(
          filter:         filter,
          count:          count,
          plus_one_count: plus_one_counts.fetch(filter, 0),
          placement:      placement
        )
      )
    end
  end

  def stale_edit?
    params[:loaded_version].present? && params[:loaded_version] != Views::Guests::Form.version(@guest)
  end

  def page_params
    params.expect(page: [ :after, :last_group_id ])
  end

  def reorder_params
    params.expect(guest_ids: [])
  end

  def reorder_move_params
    params.permit(:moved_guest_id, :guest_group_id)
  end

  def create_guest_params
    scrub_guest_group(
      scrub_category(params.expect(guest: GUEST_ATTRIBUTES))
    )
  end

  # RSVP is only assignable on update — it is set from the inline control, never at create time.
  def update_guest_params
    @update_guest_params ||= scrub_priority_level(
      scrub_rsvp_status(
        scrub_guest_group(
          scrub_category(params.expect(guest: [ *GUEST_ATTRIBUTES, :rsvp_status, :plus_one_rsvp_status, :priority_level ]))
        )
      )
    )
  end

  def priority_change?
    update_guest_params.keys == [ "priority_level" ]
  end

  def scrub_category(permitted)
    cat_id = permitted[:guest_category_id]
    permitted.delete(:guest_category_id) if cat_id.present? && !current_event.guest_categories.exists?(cat_id.to_i)
    permitted
  end

  def scrub_guest_group(permitted)
    guest_group_id = permitted[:guest_group_id]
    permitted.delete(:guest_group_id) if guest_group_id.present? && !current_event.guest_groups.exists?(guest_group_id.to_i)
    permitted
  end

  # An unknown enum value would raise on assignment, so drop it rather than 500.
  def scrub_rsvp_status(permitted)
    status = permitted[:rsvp_status]
    permitted.delete(:rsvp_status) if status.present? && !Guest.rsvp_statuses.key?(status)
    permitted.delete(:plus_one_rsvp_status) unless PLUS_ONE_RSVP_STATUSES.include?(permitted[:plus_one_rsvp_status])
    permitted
  end

  def scrub_priority_level(permitted)
    return permitted unless permitted.key?(:priority_level)

    level = permitted[:priority_level]
    return permitted.merge(priority_level: nil) if level.blank?

    permitted.delete(:priority_level) unless Guest::PRIORITY_LEVEL_LABELS.key?(Integer(level, exception: false))
    permitted
  end
end
