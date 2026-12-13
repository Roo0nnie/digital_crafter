import { buildVersionPolicy } from "./mobile.service"

jest.mock("@/config/env.config", () => ({ env: {} }))

describe("buildVersionPolicy", () => {
	it("reports no policy for a platform that is not configured", () => {
		expect(buildVersionPolicy({})).toEqual({
			android: { minimumVersion: null, latestVersion: null, storeUrl: null },
			ios: { minimumVersion: null, latestVersion: null, storeUrl: null },
		})
	})

	it("keeps each platform's settings separate", () => {
		expect(
			buildVersionPolicy({
				MOBILE_ANDROID_MIN_VERSION: "1.2.0",
				MOBILE_ANDROID_LATEST_VERSION: "1.4.0",
				MOBILE_ANDROID_STORE_URL: "https://play.google.com/store/apps/details?id=com.example.app",
				MOBILE_IOS_LATEST_VERSION: "1.3.0",
			})
		).toEqual({
			android: {
				minimumVersion: "1.2.0",
				latestVersion: "1.4.0",
				storeUrl: "https://play.google.com/store/apps/details?id=com.example.app",
			},
			ios: { minimumVersion: null, latestVersion: "1.3.0", storeUrl: null },
		})
	})
})
