package auth

type RegisterRequest struct {
	FirstName       string `json:"first_name"`
	LastName        string `json:"last_name"`
	Phone           string `json:"phone"`
	Email           string `json:"email"`
	Password        string `json:"password"`
	ConfirmPassword string `json:"confirm_password"`
	Sexe            string `json:"sexe"`
	Photo           string `json:"photo"`
	Role            string `json:"role"`
}

type RegisterDriverRequest struct {

	// Compte utilisateur
	FirstName       string `json:"first_name"`
	LastName        string `json:"last_name"`
	Phone           string `json:"phone"`
	Email           string `json:"email"`
	Password        string `json:"password"`
	ConfirmPassword string `json:"confirm_password"`
	Sexe            string `json:"sexe"`
	Photo           string `json:"photo"`

	// Dossier chauffeur
	DateNaissance string `json:"date_naissance"`

	Region string `json:"region"`

	Gouvernorat string `json:"gouvernorat"`

	Delegation string `json:"delegation"`

	MarqueVehicule string `json:"marque_vehicule"`

	ModeleVehicule string `json:"modele_vehicule"`

	AnneeVehicule int `json:"annee_vehicule"`

	Immatriculation string `json:"immatriculation"`

	PhotoPermisRecto string `json:"photo_permis_recto"`

	PhotoPermisVerso string `json:"photo_permis_verso"`

	CarteGriseRecto string `json:"carte_grise_recto"`

	CarteGriseVerso string `json:"carte_grise_verso"`

	PhotoAvantVehicule string `json:"photo_avant_vehicule"`

	PhotoCoteVehicule string `json:"photo_cote_vehicule"`
}

type LoginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}
