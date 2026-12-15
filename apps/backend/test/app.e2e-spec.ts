import { type INestApplication } from "@nestjs/common"
import { afterEach, beforeEach, describe, expect, it } from "@jest/globals"
import request from "supertest"
import { type App } from "supertest/types"

import { createApplication } from "../src/bootstrap"

describe("API versioning (e2e)", () => {
	let app: INestApplication<App>

	beforeEach(async () => {
		// The real production configuration — auth middleware, CORS, helmet, body
		// parsers, versioning — rather than a hand-rolled approximation of it.
		app = (await createApplication()) as INestApplication<App>
		await app.init()
	})

	afterEach(async () => {
		await app.close()
	})

	it("serves contract routes only under the v1 prefix", async () => {
		// What matters is that routes are version-scoped: v1 serves the route,
		// the unversioned path does not.
		const response = await request(app.getHttpServer())
			.get("/api/v1/mobile/version-policy")
			.expect(200)
		expect(response.body).toEqual(expect.any(Object))

		await request(app.getHttpServer()).get("/api/mobile/version-policy").expect(404)
	})
})
