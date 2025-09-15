use actix_web::{get, post, web, HttpResponse, Responder};
use sqlx::PgPool;
use uuid::Uuid;

use crate::auth::KeycloakAuth;
use crate::models::{CreateTask, Task};

#[get("/health")]
async fn health_check() -> impl Responder {
    HttpResponse::Ok().json(serde_json::json!({
        "status": "healthy",
        "service": "todolist-api",
        "version": "1.0.0"
    }))
}

#[post("/tasks")]
async fn create_task(
    pool: web::Data<PgPool>,
    body: web::Json<CreateTask>,
    auth: KeycloakAuth, // ✅ Extracted automatically
) -> impl Responder {
    let username = auth.0.preferred_username.unwrap_or("unknown".to_string());
    println!("User {} is creating a task", username);

    let task = sqlx::query_as::<_, Task>(
        "INSERT INTO tasks (id, title, completed, user_id, created_at, updated_at)
         VALUES ($1, $2, false, $3, now(), now())
         RETURNING *",
    )
    .bind(Uuid::new_v4())
    .bind(&body.title)
    .bind(&auth.0.sub)
    .fetch_one(pool.get_ref())
    .await;

    match task {
        Ok(task) => HttpResponse::Ok().json(task),
        Err(err) => {
            eprintln!("DB error: {:?}", err);
            HttpResponse::InternalServerError().finish()
        }
    }
}

#[get("/tasks")]
async fn list_tasks(pool: web::Data<PgPool>, auth: KeycloakAuth) -> impl Responder {
    let tasks = sqlx::query_as::<_, Task>(
        "SELECT * FROM tasks WHERE user_id = $1 ORDER BY created_at DESC",
    )
    .bind(&auth.0.sub)
    .fetch_all(pool.get_ref())
    .await;

    match tasks {
        Ok(tasks) => HttpResponse::Ok().json(tasks),
        Err(err) => {
            eprintln!("DB error: {:?}", err);
            HttpResponse::InternalServerError().finish()
        }
    }
}
