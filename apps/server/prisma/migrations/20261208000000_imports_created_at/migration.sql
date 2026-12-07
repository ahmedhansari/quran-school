-- AlterTable: when an import was uploaded (storage cleanup needs it). Additive.
ALTER TABLE "imports" ADD COLUMN "created_at" TIMESTAMPTZ NOT NULL DEFAULT now();
