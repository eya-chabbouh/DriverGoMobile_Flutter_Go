package auth

import (
	"strconv"

	"os"

	"github.com/gofiber/fiber/v3"
)

type Handler struct {
	Service *Service
}

func (h *Handler) Register(c fiber.Ctx) error {

	var req RegisterRequest

	req.FirstName = c.FormValue("first_name")
	req.LastName = c.FormValue("last_name")
	req.Phone = c.FormValue("phone")
	req.Email = c.FormValue("email")
	req.Sexe = c.FormValue("sexe")
	req.Password = c.FormValue("password")
	req.ConfirmPassword = c.FormValue("confirm_password")
	req.Role = c.FormValue("role")
	photo := upload(c, "photo", "users")

	user, err := h.Service.Register(req, photo)
	if err != nil {
		return c.Status(500).JSON(fiber.Map{
			"error": err.Error(),
		})
	}

	return c.JSON(fiber.Map{
		"id":    user.ID,
		"email": user.Email,
	})
}

// 🚗 REGISTER DRIVER
func (h *Handler) RegisterDriver(c fiber.Ctx) error {

	var req RegisterDriverRequest

	// 👤 TEXT
	req.FirstName = c.FormValue("first_name")
	req.LastName = c.FormValue("last_name")
	req.Phone = c.FormValue("phone")
	req.Email = c.FormValue("email")
	req.Password = c.FormValue("password")
	req.ConfirmPassword = c.FormValue("confirm_password")
	req.Sexe = c.FormValue("sexe")
	req.DateNaissance = c.FormValue("date_naissance")
	req.Region = c.FormValue("region")
	req.Gouvernorat = c.FormValue("gouvernorat")
	req.Delegation = c.FormValue("delegation")
	req.MarqueVehicule = c.FormValue("marque_vehicule")
	req.ModeleVehicule = c.FormValue("modele_vehicule")
	req.Immatriculation = c.FormValue("immatriculation")

	annee, _ := strconv.Atoi(c.FormValue("annee_vehicule"))
	req.AnneeVehicule = annee

	// 📷 IMAGES (on stocke seulement PATH temporairement)
	req.PhotoPermisRecto = upload(c, "photo_permis_recto", "permis")
	req.PhotoPermisVerso = upload(c, "photo_permis_verso", "permis")
	req.CarteGriseRecto = upload(c, "carte_grise_recto", "carte_grise")
	req.CarteGriseVerso = upload(c, "carte_grise_verso", "carte_grise")
	req.PhotoAvantVehicule = upload(c, "photo_avant_vehicule", "vehicules")
	req.PhotoCoteVehicule = upload(c, "photo_cote_vehicule", "vehicules")
	photo := upload(c, "photo", "users")

	// 🚀 CALL SERVICE
	user, err := h.Service.RegisterDriver(req, photo)
	if err != nil {
		return c.Status(500).JSON(fiber.Map{"error": err.Error()})
	}

	return c.JSON(fiber.Map{
		"id":    user.ID,
		"email": user.Email,
	})
}

func upload(c fiber.Ctx, field string, folder string) string {
	file, err := c.FormFile(field)
	if err != nil {
		return ""
	}
	os.MkdirAll("storage/"+folder, os.ModePerm)

	path := "storage/" + folder + "/" + file.Filename

	_ = c.SaveFile(file, path)

	return path
}

func (h *Handler) Login(c fiber.Ctx) error {

	var req LoginRequest

	if err := c.Bind().Body(&req); err != nil {
		return c.Status(400).JSON(fiber.Map{"error": err.Error()})
	}

	token, user, err := h.Service.Login(req)
	if err != nil {
		return c.Status(401).JSON(fiber.Map{"error": err.Error()})
	}

	return c.JSON(fiber.Map{
		"token": token,
		"user":  user,
	})
}
