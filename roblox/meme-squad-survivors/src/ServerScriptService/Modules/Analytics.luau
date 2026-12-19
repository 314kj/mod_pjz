-- Creator Hub analytics funnels: see exactly where new players drop off (onboarding)
-- and how far a run gets (recurring RunFlow funnel). Steps are player milestones only.
-- Dashboards: Creator Hub > Analytics > Funnels. Split by device there to catch mobile/console problems.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}
Analytics.DataService = nil -- set by Main

Analytics.ONBOARDING = {
	"Player Joined",
	"Started First Run",
	"First Hamster Defeated",
	"Cleared Wave 1",
	"Bought First Shop Item",
	"Reached Wave 5",
	"Finished First Run",
	"Started Second Run",
}
local RUN_STEPS = { "Run Started", "Cleared Wave 3", "Cleared Wave 5", "Cleared Wave 10", "Cleared Wave 20", "Victory" }
Analytics.RUN = { started = 1, w3 = 2, w5 = 3, w10 = 4, w20 = 5, victory = 6 }

-- one-time onboarding step; each step is logged once per account
function Analytics.onboard(player, step)
	local d = Analytics.DataService and Analytics.DataService.get(player)
	if not d then return end
	d.onboard = d.onboard or {}
	if d.onboard[step] then return end
	d.onboard[step] = true
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, step, Analytics.ONBOARDING[step])
end

-- recurring funnel, one session per player per run
function Analytics.runStep(player, runId, step)
	pcall(AnalyticsService.LogFunnelStepEvent, AnalyticsService, player, "RunFlow", tostring(runId) .. "-" .. player.UserId, step, RUN_STEPS[step])
end

return Analytics
