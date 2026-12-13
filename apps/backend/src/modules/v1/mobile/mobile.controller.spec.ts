import { Test, type TestingModule } from "@nestjs/testing"

import { MobileController } from "./mobile.controller"
import { MobileService } from "./mobile.service"

jest.mock("@orpc/nest", () => ({
	Implement: () => () => undefined,
}))

jest.mock("@thallesp/nestjs-better-auth", () => ({
	AllowAnonymous: () => () => undefined,
}))

jest.mock("@orpc/server", () => ({
	implement: jest.fn(() => ({
		handler: jest.fn((fn: () => unknown) => fn()),
	})),
}))

jest.mock("@/config/api-versions.config", () => ({
	v1: { mobile: { versionPolicy: {} } },
}))

jest.mock("@/config/env.config", () => ({
	env: {
		MOBILE_IOS_MIN_VERSION: "2.0.0",
		MOBILE_IOS_STORE_URL: "https://apps.apple.com/app/id000000000",
	},
}))

describe("MobileController", () => {
	let controller: MobileController

	beforeEach(async () => {
		const module: TestingModule = await Test.createTestingModule({
			controllers: [MobileController],
			providers: [MobileService],
		}).compile()

		controller = module.get(MobileController)
	})

	it("returns the policy read from the environment", async () => {
		await expect(controller.versionPolicy()).resolves.toEqual({
			android: { minimumVersion: null, latestVersion: null, storeUrl: null },
			ios: {
				minimumVersion: "2.0.0",
				latestVersion: null,
				storeUrl: "https://apps.apple.com/app/id000000000",
			},
		})
	})
})
