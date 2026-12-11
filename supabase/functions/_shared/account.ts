import { body, HttpError, requireUser, service } from "./http.ts";

export async function removeAccount(req: Request): Promise<{ deleted: true }> {
  const account = await requireUser(req);
  const request = await body(req);
  if (request.confirmation !== "delete") throw new HttpError(400, "confirmation_required");
  // Only uses the ID from the freshly verified session, never an ID in the body.
  const { error } = await service().auth.admin.deleteUser(account.id);
  if (error) {
    console.error("account deletion failed", error.code);
    throw new HttpError(503, "temporarily_unavailable");
  }
  return { deleted: true };
}
