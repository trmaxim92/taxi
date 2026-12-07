class ReviewsController < ApplicationController
  def index
    @reviews = Review.published.ordered
    set_seo_meta(
      title: "Работа в Яндекс Такси: отзывы водителей — Таксопарк Космо",
      description: "Отзывы водителей о работе в Яндекс Такси через Таксопарк Космо: подключение, документы, условия сотрудничества и выплаты.",
      h1: "Отзывы о работе в Яндекс Такси",
      robots: @reviews.any? ? "index,follow" : "noindex,follow"
    )
  end
end
