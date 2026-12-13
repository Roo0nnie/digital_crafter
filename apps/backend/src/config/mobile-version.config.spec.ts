import { appVersionFromEnv, storeUrlFromEnv } from "@/config/mobile-version.config"

describe("appVersionFromEnv", () => {
	it.each(["1.0.0", "10.20.30"])("accepts %s", value => {
		expect(appVersionFromEnv.parse(value)).toBe(value)
	})

	it.each(["1.0", "1.0.0+5", "v1.0.0", "1.0.0-beta", ""])("rejects %s", value => {
		expect(appVersionFromEnv.safeParse(value).success).toBe(false)
	})
})

describe("storeUrlFromEnv", () => {
	it("accepts an https store URL", () => {
		const url = "https://play.google.com/store/apps/details?id=com.example.app"
		expect(storeUrlFromEnv.parse(url)).toBe(url)
	})

	it.each(["http://example.com/app", "market://details?id=com.example.app", "not a url"])(
		"rejects %s",
		value => {
			expect(storeUrlFromEnv.safeParse(value).success).toBe(false)
		}
	)
})
