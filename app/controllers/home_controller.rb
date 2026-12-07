class HomeController < ApplicationController
  def index
    @cities = City.indexable.ordered
    @featured_cities = City.indexable.featured.ordered.presence || @cities.limit(8)
    @faqs = Faq.published.for_scope("home").ordered.limit(12)
    @tariffs = Tariff.active.ordered
    @page = Page.find_by(page_type: "home", published: true)
    @selected_city_referral = selected_city ? current_referral_link(city: selected_city) : current_referral_link

    park_fee = SiteSetting.get("park_commission_percent", "2")
    withdraw_fee = SiteSetting.get("withdrawal_fee_percent", "1")

    set_seo_meta(
      @page,
      title: "Работа в Яндекс Такси на своём автомобиле — Таксопарк Космо",
      description: "Работа в Яндекс Такси 2026: подключение водителей на своём авто по всей России, без аренды. Комиссия парка #{park_fee}%, вывод — #{withdraw_fee}%. Оставьте заявку онлайн.",
      h1: "Работа в Яндекс Такси на собственном автомобиле"
    )
  end
end
