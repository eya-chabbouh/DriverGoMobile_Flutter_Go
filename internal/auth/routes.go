package auth

import (
	"github.com/gofiber/fiber/v3"
)

func Routes(app fiber.Router, h *Handler) {

	auth := app.Group("/auth")

	auth.Post("/login", h.Login)
	auth.Post("/register", h.Register)
	auth.Post("/register/chauffeur", h.RegisterDriver)
}
