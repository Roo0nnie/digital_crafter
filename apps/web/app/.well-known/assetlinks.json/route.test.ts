// @vitest-environment node
import { afterEach, describe, expect, it, vi } from "vitest"

const FINGERPRINT = Array.from({ length: 32 }, () => "AB").join(":")

afterEach(() => {
	vi.unstubAllEnvs()
	vi.resetModules()
})

describe("/.well-known/assetlinks.json", () => {
	it("answers 404 when the mobile app is not configured", async () => {
		const { GET } = await import("./route")
		expect(GET().status).toBe(404)
	})

	it("serves the statement list when configured", async () => {
		vi.stubEnv("MOBILE_ANDROID_PACKAGES", "com.acme.shop")
		vi.stubEnv("MOBILE_ANDROID_SHA256_FINGERPRINTS", FINGERPRINT)
		const { GET } = await import("./route")

		const response = GET()

		expect(response.status).toBe(200)
		const body = (await response.json()) as { target: { package_name: string } }[]
		expect(body[0]?.target.package_name).toBe("com.acme.shop")
	})
})
