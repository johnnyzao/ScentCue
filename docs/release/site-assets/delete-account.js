"use strict";

const form = document.querySelector("#delete-form");
const unavailable = document.querySelector("#unavailable");
const status = document.querySelector("#request-status");
const email = document.querySelector("#email");
const password = document.querySelector("#password");
const confirmation = document.querySelector("#confirm");
const controls = form.querySelector("fieldset");
const backend = form.dataset.backend.replace(/\/$/, "");
const publishableKey = form.dataset.key;

async function post(path, body, accessToken) {
  const headers = { "Content-Type": "application/json", apikey: publishableKey };
  if (accessToken) headers.Authorization = "Bearer " + accessToken;
  return fetch(backend + path, {
    method: "POST",
    headers,
    body: JSON.stringify(body),
    cache: "no-store",
    credentials: "omit",
    redirect: "error",
    referrerPolicy: "no-referrer",
    signal: AbortSignal.timeout(20000)
  });
}

function update(message) {
  status.textContent = message;
  status.focus();
}

async function submit(event) {
  event.preventDefault();
  if (!confirmation.checked || controls.disabled) return;
  controls.disabled = true;
  status.textContent = form.dataset.pending;
  let deleted = false;
  try {
    const signIn = post("/auth/v1/token?grant_type=password", {
      email: email.value.trim(),
      password: password.value
    });
    password.value = "";
    const authenticated = await signIn;
    if ([400, 401, 403, 422].includes(authenticated.status)) {
      update(form.dataset.loginError);
      return;
    }
    if (!authenticated.ok) throw new Error("sign-in failed");
    const { access_token: accessToken } = await authenticated.json();
    if (typeof accessToken !== "string" || accessToken.length === 0) {
      throw new Error("missing access token");
    }
    try {
      const result = await post("/functions/v1/delete-account", { confirmation: "delete" }, accessToken);
      if (!result.ok || (await result.json()).deleted !== true) {
        throw new Error("deletion unconfirmed");
      }
      deleted = true;
      form.reset();
      form.hidden = true;
      update(form.dataset.success);
    } finally {
      // Revoke the temporary session when the deletion request is unsuccessful.
      if (!deleted) {
        try {
          await fetch(backend + "/auth/v1/logout?scope=local", {
            method: "POST",
            headers: { apikey: publishableKey, Authorization: "Bearer " + accessToken },
            credentials: "omit",
            redirect: "error",
            referrerPolicy: "no-referrer",
            signal: AbortSignal.timeout(3000)
          });
        } catch {
          // The deletion can be retried if the backend is unavailable.
        }
      }
    }
  } catch {
    update(form.dataset.again);
  } finally {
    controls.disabled = false;
  }
}

if (backend.startsWith("https://") && publishableKey.startsWith("sb_publishable_")) {
  form.addEventListener("submit", submit);
  form.hidden = false;
  unavailable.hidden = true;
}
