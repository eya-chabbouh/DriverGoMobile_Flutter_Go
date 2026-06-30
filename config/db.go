package config

import (
	"context"
	"log"

	"entgo.io/ent/dialect"
	_ "github.com/lib/pq"

	"taxi_backend/ent"
)

func ConnectDB() *ent.Client {
	client, err := ent.Open(dialect.Postgres,
		"host=127.0.0.1 port=5432 user=postgres password=admin dbname=DriverGO sslmode=disable")

	if err != nil {
		log.Fatal("DB connection error:", err)
	}

	// auto migration
	if err := client.Schema.Create(context.Background()); err != nil {
		log.Fatal("Schema error:", err)
	}

	return client
}
