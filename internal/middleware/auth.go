package middleware

import (
	"strings"

	"github.com/gofiber/fiber/v3"
	"github.com/golang-jwt/jwt/v5"
)

var jwtSecret = []byte("secret_key_taxi_app")

func AuthRequired(role string) fiber.Handler {

	return func(c fiber.Ctx) error {

		authHeader := c.Get("Authorization")

		if authHeader == "" {
			return c.Status(401).JSON(fiber.Map{"error": "no token"})
		}

		tokenString := strings.Replace(authHeader, "Bearer ", "", 1)

		token, err := jwt.Parse(tokenString, func(t *jwt.Token) (interface{}, error) {
			return jwtSecret, nil
		})

		if err != nil || !token.Valid {
			return c.Status(401).JSON(fiber.Map{"error": "invalid token"})
		}

		claims := token.Claims.(jwt.MapClaims)

		userRole := claims["role"].(string)

		// 🚨 ROLE CHECK
		if role != "" && userRole != role {
			return c.Status(403).JSON(fiber.Map{
				"error": "access denied",
			})
		}

		c.Locals("user_id", claims["user_id"])
		c.Locals("role", userRole)

		return c.Next()
	}
}
