package main

import (
	"log"

	"taxi_backend/config"
	"taxi_backend/internal/auth"

	"github.com/gofiber/fiber/v3"
)

func main() {
	app := fiber.New()

	db := config.ConnectDB()
	_ = db

	// 🔧 init service + handler
	authService := &auth.Service{DB: db}
	authHandler := &auth.Handler{Service: authService}

	// 🌐 routes
	auth.Routes(app, authHandler)

	app.Get("/", func(c fiber.Ctx) error {
		return c.JSON(fiber.Map{
			"message": "API + DB connected 🚀",
		})
	})

	log.Fatal(app.Listen(":3000"))
}
