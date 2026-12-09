# frozen_string_literal: true

module Views::Guests::SortableList
  private

  def sortable_list_data(guest_group_id)
    {
      controller:                 "sortable",
      sortable_url_value:         reorder_guests_path,
      sortable_group_value:       "guests",
      sortable_group_id_value:    guest_group_id,
      sortable_group_param_value: "guest_group_id",
      sortable_moved_param_value: "moved_guest_id",
      sortable_ids_param_value:   "guest_ids[]"
    }
  end
end
