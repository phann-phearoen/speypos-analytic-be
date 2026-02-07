module Pagination
  extend ActiveSupport::Concern

  DEFAULT_PER_PAGE = 50
  MAX_PER_PAGE = 200

  private

  def paginate(scope, page_param: params[:page], per_page_param: params[:per_page])
    page = normalized_page(page_param)
    per_page = normalized_per_page(per_page_param)

    offset = (page - 1) * per_page
    paged_scope = scope.offset(offset).limit(per_page)

    total = scope.unscope(:limit, :offset).count
    [paged_scope, pagination_meta(page, per_page, total, paged_scope.size)]
  end

  def pagination_meta(page, per_page, total, count)
    total_pages = (total.to_f / per_page).ceil

    {
      page: page,
      per_page: per_page,
      count: count,
      total: total,
      total_pages: total_pages.zero? ? 1 : total_pages,
      next_page: page < total_pages ? page + 1 : nil,
      prev_page: page > 1 ? page - 1 : nil
    }.compact
  end

  def normalized_page(page_param)
    page = (page_param || 1).to_i
    page < 1 ? 1 : page
  end

  def normalized_per_page(per_page_param)
    per_page = (per_page_param || DEFAULT_PER_PAGE).to_i
    per_page = MAX_PER_PAGE if per_page > MAX_PER_PAGE
    per_page < 1 ? 1 : per_page
  end
end
