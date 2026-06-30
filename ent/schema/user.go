package schema

import (
	"entgo.io/ent"
	"entgo.io/ent/schema/edge"
	"entgo.io/ent/schema/field"
)

type User struct {
	ent.Schema
}

func (User) Edges() []ent.Edge {
	return []ent.Edge{
		edge.To("driver_application", DriverApplication.Type).
			Unique(),
	}
}

func (User) Fields() []ent.Field {
	return []ent.Field{

		field.String("first_name"),

		field.String("last_name"),

		field.String("phone").Unique(),
		field.String("email").Unique(),

		field.String("password"),

		field.Enum("sexe").
			Values("homme", "femme"),

		field.String("photo").Optional(),

		field.Enum("role").
			Values("admin", "chauffeur", "client"),

		field.Enum("status").
			Values("pending", "accepter", "refuser"),
	}
}
