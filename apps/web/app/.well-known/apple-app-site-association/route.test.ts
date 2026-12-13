// @vitest-environment node
import { afterEach, describe, expect, it, vi } from "vitest"

afterEach(() => {
	vi.unstubAllEnvs()
	vi.resetModules()
})

describe("/.well-known/apple-app-site-association", () => {
	it("answers 404 when the mobile app is not configured", async () => {
		const { GET } = await import("./route")
		expect(GET().status).toBe(404)
	})

	it("serves the association when configured", async () => {
		vi.stubEnv("MOBILE_IOS_APP_IDS", "ABCDE12345.com.acme.shop")
		const { GET } = await import("./route")

		const response = GET()

		expect(response.status).toBe(200)
		expect(response.headers.get("content-type")).toContain("application/json")
		const body = (await response.json()) as { applinks: { details: { appIDs: string[] }[] } }
		expect(body.applinks.details[0]?.appIDs).toEqual(["ABCDE12345.com.acme.shop"])
	})
})
