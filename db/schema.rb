# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_21_000100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "account_collaborator_invites", force: :cascade do |t|
    t.datetime "accepted_at"
    t.integer "access_level", default: 0, null: false
    t.bigint "accepted_by_id"
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "expires_at", null: false
    t.bigint "inviter_id", null: false
    t.integer "role", default: 0, null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["accepted_by_id"], name: "index_account_collaborator_invites_on_accepted_by_id"
    t.index ["account_id", "email"], name: "index_collaborator_invites_on_pending_email_per_account", unique: true, where: "(accepted_at IS NULL)"
    t.index ["account_id"], name: "index_account_collaborator_invites_on_account_id"
    t.index ["inviter_id"], name: "index_account_collaborator_invites_on_inviter_id"
    t.index ["token"], name: "index_account_collaborator_invites_on_token", unique: true
  end

  create_table "account_users", force: :cascade do |t|
    t.integer "access_level", default: 0, null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.boolean "owner", default: false, null: false
    t.integer "role", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id", "user_id"], name: "index_account_users_on_account_id_and_user_id", unique: true
    t.index ["account_id"], name: "index_account_users_on_account_id"
    t.index ["account_id"], name: "index_account_users_on_one_owner_per_account", unique: true, where: "owner"
    t.index ["user_id"], name: "index_account_users_on_user_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "currency", default: "PHP", null: false
    t.string "name", null: false
    t.string "time_zone", default: "Asia/Manila", null: false
    t.datetime "updated_at", null: false
    t.integer "kind", default: 0, null: false
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "actor_id"
    t.string "body"
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.integer "kind", null: false
    t.date "reference_date"
    t.bigint "subject_id", null: false
    t.string "subject_type", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.string "url"
    t.index ["account_id", "created_at"], name: "index_activities_on_account_id_and_created_at"
    t.index ["account_id", "subject_type", "subject_id", "kind"], name: "index_activities_on_account_and_payment_milestone", unique: true, where: "(kind = ANY (ARRAY[0, 1, 2]))"
    t.index ["account_id"], name: "index_activities_on_account_id"
    t.index ["actor_id"], name: "index_activities_on_actor_id"
    t.index ["subject_type", "subject_id"], name: "index_activities_on_subject"
  end

  create_table "addresses", force: :cascade do |t|
    t.bigint "addressable_id", null: false
    t.string "addressable_type", null: false
    t.string "city"
    t.string "country"
    t.datetime "created_at", null: false
    t.text "line1"
    t.text "line2"
    t.string "state"
    t.datetime "updated_at", null: false
    t.index ["addressable_type", "addressable_id"], name: "index_addresses_on_addressable", unique: true
  end

  create_table "budget_items", force: :cascade do |t|
    t.decimal "allocated_cost", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.text "notes"
    t.integer "position", default: 0, null: false
    t.bigint "supplier_category_id"
    t.datetime "updated_at", null: false
    t.integer "venue_role"
    t.index ["event_id", "position"], name: "index_budget_items_on_event_id_and_position"
    t.index ["event_id", "supplier_category_id"], name: "index_budget_items_on_event_id_and_supplier_category_id", unique: true, where: "(supplier_category_id IS NOT NULL)"
    t.index ["event_id", "venue_role"], name: "index_budget_items_on_event_id_and_venue_role", unique: true, where: "(venue_role IS NOT NULL)"
    t.index ["event_id"], name: "index_budget_items_on_event_id"
    t.index ["supplier_category_id"], name: "index_budget_items_on_supplier_category_id"
  end

  create_table "checklist_groups", force: :cascade do |t|
    t.bigint "checklist_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_id", "position"], name: "index_checklist_groups_on_checklist_id_and_position"
    t.index ["checklist_id"], name: "index_checklist_groups_on_checklist_id"
  end

  create_table "checklist_items", force: :cascade do |t|
    t.string "assigned_to"
    t.bigint "checklist_group_id"
    t.bigint "checklist_id", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.boolean "done", default: false, null: false
    t.date "due_date"
    t.text "notes"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_group_id"], name: "index_checklist_items_on_checklist_group_id"
    t.index ["checklist_id", "position"], name: "index_checklist_items_on_checklist_id_and_position"
    t.index ["checklist_id"], name: "index_checklist_items_on_checklist_id"
  end

  create_table "checklists", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "position"], name: "index_checklists_on_event_id_and_position"
    t.index ["event_id"], name: "index_checklists_on_event_id"
  end

  create_table "contact_channels", force: :cascade do |t|
    t.integer "channel_type", null: false
    t.bigint "contact_person_id", null: false
    t.datetime "created_at", null: false
    t.integer "position"
    t.datetime "updated_at", null: false
    t.string "value", null: false
    t.index ["contact_person_id"], name: "index_contact_channels_on_contact_person_id"
  end

  create_table "contact_inquiries", force: :cascade do |t|
    t.integer "inquirer_type", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.string "phone"
    t.string "company_name"
    t.text "message", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_contact_inquiries_on_created_at"
  end

  create_table "contact_people", force: :cascade do |t|
    t.bigint "contactable_id", null: false
    t.string "contactable_type", null: false
    t.datetime "created_at", null: false
    t.boolean "is_primary", default: false, null: false
    t.string "name", null: false
    t.integer "position"
    t.string "role"
    t.datetime "updated_at", null: false
    t.index ["contactable_type", "contactable_id"], name: "index_contact_people_on_contactable"
  end

  create_table "email_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "category", null: false
    t.datetime "unsubscribed_at"
    t.datetime "last_sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "category"], name: "index_email_subscriptions_on_user_id_and_category", unique: true
    t.index ["user_id"], name: "index_email_subscriptions_on_user_id"
  end

  create_table "entourage_tags", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "color"
    t.index ["event_id", "name"], name: "index_entourage_tags_on_event_id_and_name", unique: true
    t.index ["event_id"], name: "index_entourage_tags_on_event_id"
  end

  create_table "event_members", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "user_id"], name: "index_event_members_on_event_id_and_user_id", unique: true
    t.index ["event_id"], name: "index_event_members_on_event_id"
    t.index ["user_id"], name: "index_event_members_on_user_id"
  end

  create_table "event_suppliers", force: :cascade do |t|
    t.decimal "actual_cost", precision: 10, scale: 2
    t.datetime "booked_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.text "notes"
    t.integer "status", default: 0, null: false
    t.bigint "supplier_category_id"
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["event_id", "name"], name: "index_event_suppliers_on_event_id_and_name", unique: true
    t.index ["event_id"], name: "index_event_suppliers_on_event_id"
    t.index ["supplier_category_id"], name: "index_event_suppliers_on_supplier_category_id"
  end

  create_table "event_venues", force: :cascade do |t|
    t.decimal "actual_cost", precision: 10, scale: 2
    t.datetime "booked_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "end_at"
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.text "notes"
    t.integer "role", null: false
    t.datetime "start_at"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "venue_type", null: false
    t.string "website"
    t.index ["event_id", "role"], name: "index_event_venues_on_event_id_and_role", unique: true
    t.index ["event_id"], name: "index_event_venues_on_event_id"
  end

  create_table "events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "event_date"
    t.text "theme_description"
    t.string "title", null: false
    t.decimal "total_budget", precision: 10, scale: 2
    t.datetime "updated_at", null: false
    t.string "hashtag"
    t.jsonb "theme_colors", default: [], null: false
    t.index ["account_id"], name: "index_events_on_account_id"
  end

  create_table "guest_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_guest_categories_on_event_id"
  end

  create_table "guest_entourage_tags", force: :cascade do |t|
    t.bigint "guest_id", null: false
    t.bigint "entourage_tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["entourage_tag_id"], name: "index_guest_entourage_tags_on_entourage_tag_id"
    t.index ["guest_id", "entourage_tag_id"], name: "index_guest_entourage_tags_on_guest_id_and_entourage_tag_id", unique: true
    t.index ["guest_id"], name: "index_guest_entourage_tags_on_guest_id"
  end

  create_table "guest_groups", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "leader_id"
    t.index ["event_id", "name"], name: "index_guest_groups_on_event_id_and_name", unique: true
    t.index ["event_id"], name: "index_guest_groups_on_event_id"
    t.index ["leader_id"], name: "index_guest_groups_on_leader_id"
  end

  create_table "guests", force: :cascade do |t|
    t.integer "age_group"
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.string "first_name", null: false
    t.bigint "guest_category_id"
    t.integer "guest_of"
    t.string "last_name", null: false
    t.datetime "rsvp_at"
    t.integer "rsvp_status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "position", default: 0, null: false
    t.boolean "allow_plus_one", default: false, null: false
    t.bigint "guest_group_id"
    t.integer "priority_level", default: 3
    t.string "email"
    t.string "phone"
    t.bigint "plus_one_of_id"
    t.index ["event_id", "position"], name: "index_guests_on_event_id_and_position"
    t.index ["event_id"], name: "index_guests_on_event_id"
    t.index ["guest_category_id"], name: "index_guests_on_guest_category_id"
    t.index ["guest_group_id"], name: "index_guests_on_guest_group_id"
    t.index ["plus_one_of_id"], name: "index_guests_on_plus_one_of_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "activity_id", null: false
    t.datetime "created_at", null: false
    t.datetime "emailed_at"
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id"], name: "index_notifications_on_account_id"
    t.index ["account_id"], name: "index_notifications_on_account_id_pending_email", where: "(emailed_at IS NULL)"
    t.index ["activity_id"], name: "index_notifications_on_activity_id"
    t.index ["user_id", "account_id", "read_at"], name: "index_notifications_on_user_id_and_account_id_and_read_at"
    t.index ["user_id", "activity_id"], name: "index_notifications_on_user_id_and_activity_id", unique: true
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "payment_terms", force: :cascade do |t|
    t.integer "amount_type", default: 0, null: false
    t.decimal "amount_value", precision: 10, scale: 2, null: false
    t.integer "anchor", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "description"
    t.date "due_date"
    t.integer "offset_direction", default: 0, null: false
    t.integer "offset_unit", default: 0, null: false
    t.integer "offset_value", default: 0, null: false
    t.bigint "payable_id", null: false
    t.string "payable_type", null: false
    t.integer "percentage"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["payable_type", "payable_id", "position"], name: "index_payment_terms_on_payable_and_position"
    t.index ["payable_type", "payable_id"], name: "index_payment_terms_on_payable"
  end

  create_table "remittances", force: :cascade do |t|
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.text "notes"
    t.date "paid_at", null: false
    t.string "paid_by"
    t.bigint "payable_id", null: false
    t.string "payable_type", null: false
    t.integer "payment_method"
    t.bigint "payment_term_id"
    t.string "reference"
    t.datetime "updated_at", null: false
    t.index ["payable_type", "payable_id", "paid_at"], name: "index_remittances_on_payable_and_paid_at"
    t.index ["payable_type", "payable_id"], name: "index_remittances_on_payable"
    t.index ["payment_term_id"], name: "index_remittances_on_payment_term_id"
  end

  create_table "rsvp_pages", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.boolean "enabled", default: false, null: false
    t.string "slug"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "collects_contact_details", default: true, null: false
    t.integer "ceremony_time_lead_minutes", default: 0, null: false
    t.integer "reception_time_lead_minutes", default: 0, null: false
    t.date "closes_on"
    t.index ["event_id"], name: "index_rsvp_pages_on_event_id", unique: true
    t.index ["slug"], name: "index_rsvp_pages_on_slug", unique: true
  end

  create_table "supplier_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "name"], name: "index_supplier_categories_on_event_id_and_name", unique: true
    t.index ["event_id"], name: "index_supplier_categories_on_event_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "phone"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.jsonb "sort_preferences", default: {}, null: false
    t.datetime "terms_accepted_at"
    t.string "unconfirmed_email"
    t.datetime "updated_at", null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "account_collaborator_invites", "accounts"
  add_foreign_key "account_collaborator_invites", "users", column: "accepted_by_id"
  add_foreign_key "account_collaborator_invites", "users", column: "inviter_id"
  add_foreign_key "account_users", "accounts"
  add_foreign_key "account_users", "users"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activities", "accounts"
  add_foreign_key "activities", "users", column: "actor_id"
  add_foreign_key "budget_items", "events"
  add_foreign_key "budget_items", "supplier_categories"
  add_foreign_key "checklist_groups", "checklists"
  add_foreign_key "checklist_items", "checklist_groups"
  add_foreign_key "checklist_items", "checklists"
  add_foreign_key "checklists", "events"
  add_foreign_key "contact_channels", "contact_people"
  add_foreign_key "email_subscriptions", "users"
  add_foreign_key "entourage_tags", "events"
  add_foreign_key "event_members", "events"
  add_foreign_key "event_members", "users"
  add_foreign_key "event_suppliers", "events"
  add_foreign_key "event_suppliers", "supplier_categories"
  add_foreign_key "event_venues", "events"
  add_foreign_key "events", "accounts"
  add_foreign_key "guest_categories", "events"
  add_foreign_key "guest_entourage_tags", "entourage_tags"
  add_foreign_key "guest_entourage_tags", "guests"
  add_foreign_key "guest_groups", "events"
  add_foreign_key "guest_groups", "guests", column: "leader_id", on_delete: :nullify
  add_foreign_key "guests", "events"
  add_foreign_key "guests", "guest_groups", on_delete: :nullify
  add_foreign_key "guests", "guests", column: "plus_one_of_id", on_delete: :cascade
  add_foreign_key "notifications", "accounts"
  add_foreign_key "notifications", "activities"
  add_foreign_key "notifications", "users"
  add_foreign_key "remittances", "payment_terms"
  add_foreign_key "rsvp_pages", "events", on_delete: :cascade
  add_foreign_key "supplier_categories", "events"
end
