module Pagination
  extend ActiveSupport::Concern

  DEFAULT_PER_PAGE = 50
  MAX_PER_PAGE = 200

  private

  def paginate(scope, page_param: params[:page], per_page_param: params[:per_page])
    page = (page_param || 1).to_i
    per_page = (per_page_param || DEFAULT_PER_PAGE).to_i

    page = 1 if page < 1
    per_page = MAX_PER_PAGE if per_page > MAX_PER_PAGE
    per_page = 1 if per_page < 1

    records = scope.offset((page - 1) * per_page).limit(per_page)

    [records, pagination_meta(page, per_page, records.size)]
  end

  def pagination_meta(page, per_page, count)
    {
      page: page,
      per_page: per_page,
      count: count
    }
  end
end
