import { removeAccount } from "../_shared/account.ts";
import { serve } from "../_shared/http.ts";

serve(removeAccount, { browser: true });
