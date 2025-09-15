// GitOps test change at 2025-09-11 09:08:12
mod auth;
mod db;
mod models;
mod routes;

use actix_web::{web, App, HttpServer};
use db::init_db;
use routes::{create_task, health_check, list_tasks};

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    dotenvy::dotenv().ok();

    // ⚡ async initialization
    let pool = init_db().await.expect("Failed to initialize DB");

    HttpServer::new(move || {
        App::new()
            .app_data(web::Data::new(pool.clone()))
            .service(health_check)
            .service(web::scope("/api").service(create_task).service(list_tasks))
    })
    .bind(("0.0.0.0", 8080))?
    .run()
    .await
}
