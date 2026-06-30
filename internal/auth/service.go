package auth

import (
	"context"
	"errors"
	"time"

	"taxi_backend/ent"
	"taxi_backend/ent/user"

	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"
)

type Service struct {
	DB *ent.Client
}

var jwtSecret = []byte("secret_key_taxi_app")

func (s *Service) Register(req RegisterRequest, photoPath string) (*ent.User, error) {

	// 🔐 check password confirmation
	if req.Password != req.ConfirmPassword {
		return nil, errors.New("passwords do not match")
	}

	// 🔐 hash password
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), 14)
	if err != nil {
		return nil, err
	}

	// 🧠 logique status selon role
	status := "accepter" // default pour client

	if req.Role == "chauffeur" {
		status = "pending" // chauffeur doit attendre admin
	}

	// 💾 save user in DB
	user, err := s.DB.User.
		Create().
		SetFirstName(req.FirstName).
		SetLastName(req.LastName).
		SetPhone(req.Phone).
		SetEmail(req.Email).
		SetPassword(string(hash)).
		SetSexe(user.Sexe(req.Sexe)).
		SetRole(user.Role(req.Role)).
		SetStatus(user.Status(status)).
		SetPhoto(photoPath).
		Save(context.Background())

	if err != nil {
		return nil, err
	}

	return user, nil
}

func (s *Service) RegisterDriver(req RegisterDriverRequest, photoPath string) (*ent.User, error) {

	// 🔐 hash password
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), 14)
	if err != nil {
		return nil, err
	}

	// 🧠 chauffeur toujours pending
	status := "pending"

	// 👤 create user
	u, err := s.DB.User.
		Create().
		SetFirstName(req.FirstName).
		SetLastName(req.LastName).
		SetPhone(req.Phone).
		SetEmail(req.Email).
		SetPassword(string(hash)).
		SetSexe(user.Sexe(req.Sexe)).
		SetRole(user.Role("chauffeur")).
		SetStatus(user.Status(status)).
		SetPhoto(photoPath).
		Save(context.Background())

	if err != nil {
		return nil, err
	}

	t, err := time.Parse("2006-01-02", req.DateNaissance)
	if err != nil {
		return nil, err
	}

	// 🚗 create driver application
	_, err = s.DB.DriverApplication.
		Create().
		SetDateNaissance(t).
		SetRegion(req.Region).
		SetGouvernorat(req.Gouvernorat).
		SetDelegation(req.Delegation).
		SetMarqueVehicule(req.MarqueVehicule).
		SetModeleVehicule(req.ModeleVehicule).
		SetAnneeVehicule(req.AnneeVehicule).
		SetImmatriculation(req.Immatriculation).
		SetPhotoPermisRecto(req.PhotoPermisRecto).
		SetPhotoPermisVerso(req.PhotoPermisVerso).
		SetCarteGriseRecto(req.CarteGriseRecto).
		SetCarteGriseVerso(req.CarteGriseVerso).
		SetPhotoAvantVehicule(req.PhotoAvantVehicule).
		SetPhotoCoteVehicule(req.PhotoCoteVehicule).
		SetUser(u).
		Save(context.Background())

	if err != nil {
		return nil, err
	}

	return u, nil
}

func (s *Service) Login(req LoginRequest) (string, *ent.User, error) {

	// 🔍 find user
	u, err := s.DB.User.
		Query().
		Where(user.EmailEQ(req.Email)).
		Only(context.Background())

	if err != nil {
		return "", nil, errors.New("user not found")
	}

	// 🔐 check password
	err = bcrypt.CompareHashAndPassword([]byte(u.Password), []byte(req.Password))
	if err != nil {
		return "", nil, errors.New("wrong password")
	}

	// 🎟 create JWT token
	token := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"user_id": u.ID,
		"role":    u.Role,
	})

	tokenString, err := token.SignedString(jwtSecret)
	if err != nil {
		return "", nil, err
	}

	return tokenString, u, nil
}
