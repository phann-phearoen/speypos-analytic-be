class MenuItemProjectionAcceptor
  Result = Struct.new(:created, :updated, :skipped, :errors, :candidates_count, keyword_init: true)

  def initialize(store:, overwrite_display_name: false, dry_run: false, suggester: nil, external_menu_item_ids: nil)
    @store = store
    @overwrite_display_name = overwrite_display_name
    @dry_run = dry_run
    @suggester = suggester || MenuItemProjectionSuggester.new(store: store)
    @external_menu_item_ids = external_menu_item_ids
  end

  def accept
    extraction = suggester.suggestions
    candidates = filtered_candidates(extraction.candidates)
    existing = store.menu_item_projections.index_by { |projection| [projection.projection_type, projection.external_menu_item_id] }

    created = []
    updated = []
    skipped = []

    candidates.each do |candidate|
      record = existing[[candidate.projection_type, candidate.external_menu_item_id]]

      if record
        handle_existing(record, candidate, updated, skipped)
      else
        if dry_run
          created << { projection_type: candidate.projection_type, external_menu_item_id: candidate.external_menu_item_id, display_name: candidate.display_name }
        else
          new_record = store.menu_item_projections.create!(
            external_menu_item_id: candidate.external_menu_item_id,
            projection_type: candidate.projection_type,
            display_name: candidate.display_name,
            first_seen_at: candidate.first_seen_at,
            last_seen_at: candidate.last_seen_at,
            created_from_batch_id: candidate.first_source_batch_id
          )

          existing[[candidate.projection_type, candidate.external_menu_item_id]] = new_record
          created << { id: new_record.id, projection_type: new_record.projection_type, external_menu_item_id: new_record.external_menu_item_id, display_name: new_record.display_name }
        end
      end
    end

    Result.new(
      created: created,
      updated: updated,
      skipped: skipped,
      errors: extraction.errors,
      candidates_count: candidates.size
    )
  end

  private

  attr_reader :store, :overwrite_display_name, :dry_run, :suggester, :external_menu_item_ids

  def filtered_candidates(candidates)
    return candidates if external_menu_item_ids.nil?

    candidates.select { |candidate| external_menu_item_ids.include?(candidate.external_menu_item_id) }
  end

  def handle_existing(record, candidate, updated, skipped)
    first_seen_at = [record.first_seen_at, candidate.first_seen_at].compact.min || candidate.first_seen_at
    last_seen_at = merged_last_seen(record, candidate)
    created_from_batch_id = record.created_from_batch_id || candidate.first_source_batch_id

    if overwrite_display_name && record.display_name != candidate.display_name
      unless dry_run
        record.update!(
          display_name: candidate.display_name,
          first_seen_at: first_seen_at,
          last_seen_at: last_seen_at,
          created_from_batch_id: created_from_batch_id
        )
      end
      updated << { id: record.id, projection_type: record.projection_type, external_menu_item_id: record.external_menu_item_id, action: "updated_display_name" }
    else
      unless dry_run
        attrs = {}
        attrs[:first_seen_at] = first_seen_at if record.first_seen_at != first_seen_at
        attrs[:last_seen_at] = last_seen_at if record.last_seen_at != last_seen_at
        attrs[:created_from_batch_id] = created_from_batch_id if record.created_from_batch_id.nil? && created_from_batch_id
        record.update!(attrs) if attrs.any?
      end
      skipped << { id: record.id, projection_type: record.projection_type, external_menu_item_id: record.external_menu_item_id, reason: "already_exists" }
    end
  end

  def merged_last_seen(record, candidate)
    [record.last_seen_at, candidate.last_seen_at].compact.max
  end
end
