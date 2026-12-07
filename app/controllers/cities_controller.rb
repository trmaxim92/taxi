class CitiesController < ApplicationController
  def index
    @cities = City.indexable.ordered
    @cities_by_region = @cities.group_by { |city| city.region.to_s.strip }
    set_seo_meta(
      title: "Работа в Яндекс Такси по всей России — города подключения",
      description: "Работаем по всей России: подключение водителей к Яндекс Такси на собственном автомобиле. Выберите город или оставьте заявку.",
      h1: "Работа в Яндекс Такси по всей России"
    )
  end

  def show
    @city = City.published.find_by!(slug: params[:slug])
    raise ActiveRecord::RecordNotFound unless @city.indexable?

    @referral_link = current_referral_link(city: @city)
    @faqs = Array(@city.faq_items)
    @cities = City.indexable.ordered
    @related_cities = City.indexable.where.not(id: @city.id)
      .order(is_featured: :desc, sort_order: :asc, name: :asc).limit(8)
    set_breadcrumbs(
      [
        { name: "Главная", url: root_url },
        { name: "Города", url: "#{request.base_url}/goroda/" },
        { name: @city.name, url: "#{request.base_url}/goroda/#{@city.slug}/" }
      ]
    )
    set_seo_meta(
      @city,
      title: @city.seo_title.presence || "Работа в такси #{@city.name_prepositional} — подключение к Яндекс Такси",
      description: @city.seo_description.presence || "Работа водителем в Яндекс Такси #{@city.name_prepositional} через Таксопарк Космо: подключение на собственном автомобиле, условия сотрудничества и регистрация.",
      h1: @city.h1.presence || "Работа в такси #{@city.name_prepositional}",
      robots: @city.indexable? ? (@city.robots_meta.presence || "index,follow") : "noindex,follow"
    )
  end
end
