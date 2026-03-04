class MenuItemProjectionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_store
  before_action -> { require_store_owner!(@store) }
  before_action :set_projection, only: :show

  def index
    projections = @store.menu_item_projections.order(:display_name)
    paginated, pagination = paginate(projections)

    render_success({ menu_item_projections: paginated.map { |p| projection_payload(p) } }, status: :ok, meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list create suggestions accept_suggestions] })
  end

  def show
    render_success(projection_payload(@projection), status: :ok, meta: { required_role: "owner", allowed_actions: %w[show suggestions accept_suggestions] })
  end

  def suggestions
    result = MenuItemProjectionSuggester.new(store: @store).suggestions
    sorted_candidates = result.candidates.sort_by { |c| c.display_name.downcase }
    existing_projections = @store.menu_item_projections.index_by { |projection| [projection.projection_type, projection.external_menu_item_id] }

    page = normalized_page(params[:page])
    per_page = normalized_per_page(params[:per_page])
    offset = (page - 1) * per_page
    paginated = sorted_candidates.slice(offset, per_page) || []
    pagination = pagination_meta(page, per_page, sorted_candidates.size, paginated.size)

    render_success(
      { suggestions: paginated.map { |candidate| suggestion_payload(candidate, existing_projections) }, extraction_errors: result.errors },
      status: :ok,
      meta: { pagination: pagination, required_role: "owner", allowed_actions: %w[list create suggestions accept_suggestions] }
    )
  end

  def create
    projection = @store.menu_item_projections.new(projection_params)

    if projection.save
      render_success(projection_payload(projection), status: :created, meta: { required_role: "owner", allowed_actions: %w[show suggestions accept_suggestions] })
    else
      render_error(code: "invalid_menu_item_projection", message: "Validation failed", details: projection.errors.full_messages, status: :unprocessable_entity)
    end
  end

  def accept_suggestions
    overwrite = ActiveModel::Type::Boolean.new.cast(params[:overwrite_display_name])
    dry_run = ActiveModel::Type::Boolean.new.cast(params[:dry_run])
    external_menu_item_ids = normalize_external_menu_item_ids(params[:external_menu_item_ids])

    result = MenuItemProjectionAcceptor.new(
      store: @store,
      overwrite_display_name: overwrite,
      dry_run: dry_run,
      external_menu_item_ids: external_menu_item_ids
    ).accept

    render_success(
      { summary: acceptance_summary(result) },
      status: :ok,
      meta: { required_role: "owner", allowed_actions: %w[list create suggestions accept_suggestions] }
    )
  end

  private

  def set_store
    @store = Store.find(params[:store_id])
  end

  def set_projection
    @projection = @store.menu_item_projections.find(params[:id])
  end

  def projection_params
    params.require(:menu_item_projection).permit(:external_menu_item_id, :display_name, :projection_type)
  end

  def normalize_external_menu_item_ids(raw_ids)
    return nil if raw_ids.nil?

    values =
      case raw_ids
      when String
        raw_ids.split(",")
      when Array
        raw_ids
      else
        Array.wrap(raw_ids)
      end

    values.map { |value| value.to_s.strip }.reject(&:blank?).uniq
  end

  def projection_payload(projection)
    {
      id: projection.id,
      store_id: projection.store_id,
      external_menu_item_id: projection.external_menu_item_id,
      projection_type: projection.projection_type,
      display_name: projection.display_name,
      first_seen_at: projection.first_seen_at,
      last_seen_at: projection.last_seen_at,
      created_from_batch_id: projection.created_from_batch_id
    }
  end

  def suggestion_payload(candidate, existing_projections)
    exists = existing_projections.key?([candidate.projection_type, candidate.external_menu_item_id])

    {
      external_menu_item_id: candidate.external_menu_item_id,
      projection_type: candidate.projection_type,
      display_name: candidate.display_name,
      exists: exists,
      occurrence_count: candidate.occurrence_count,
      first_seen_at: candidate.first_seen_at,
      last_seen_at: candidate.last_seen_at,
      source_batch_ids: candidate.source_batch_ids
    }
  end

  def acceptance_summary(result)
    {
      created: result.created,
      updated: result.updated,
      skipped: result.skipped,
      extraction_errors: result.errors,
      counts: {
        candidates: result.candidates_count,
        created: result.created.size,
        updated: result.updated.size,
        skipped: result.skipped.size
      }
    }
  end
end
