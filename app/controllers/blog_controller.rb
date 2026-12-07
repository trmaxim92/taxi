class BlogController < ApplicationController
  def index
    set_seo_meta(
      title: "Блог — Таксопарк Космо",
      description: "Информационный раздел о работе в Яндекс Такси на собственном автомобиле. Материалы появятся позже.",
      h1: "Блог",
      robots: "noindex,follow"
    )
  end
end
