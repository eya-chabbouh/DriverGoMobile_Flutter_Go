package schema

import (
	"entgo.io/ent"
	"entgo.io/ent/schema/edge"
	"entgo.io/ent/schema/field"
)

type DriverApplication struct {
	ent.Schema
}

func (DriverApplication) Fields() []ent.Field {
	return []ent.Field{

		field.Time("date_naissance"),

		field.String("region"),

		field.String("gouvernorat"),

		field.String("delegation"),

		field.String("marque_vehicule"),

		field.String("modele_vehicule"),

		field.Int("annee_vehicule"),

		field.String("immatriculation"),

		field.String("photo_permis_recto"),

		field.String("photo_permis_verso"),

		field.String("carte_grise_recto"),

		field.String("carte_grise_verso"),

		field.String("photo_avant_vehicule"),

		field.String("photo_cote_vehicule"),
	}
}

func (DriverApplication) Edges() []ent.Edge {
	return []ent.Edge{
		edge.From("user", User.Type).
			Ref("driver_application").
			Unique().
			Required(),
	}
}
