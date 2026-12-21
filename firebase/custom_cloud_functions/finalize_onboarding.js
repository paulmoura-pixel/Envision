const functions = require("firebase-functions");
const admin = require("firebase-admin");

// FlutterFlow initializes Firebase Admin automatically.

exports.finalizeOnboarding = functions.https.onCall(async (data, context) => {
  const HttpsError = functions.https.HttpsError;

  if (!context.auth || !context.auth.uid) {
    throw new HttpsError("unauthenticated", "Please sign in again.");
  }

  const uid = context.auth.uid;
  const p = data && data.payload;

  if (!p || typeof p !== "object" || Array.isArray(p)) {
    throw new HttpsError("invalid-argument", "Invalid onboarding information.");
  }

  const fullName = String(p.fullName || "")
    .trim()
    .replace(/\s+/g, " ");

  const username = String(p.username || "")
    .trim()
    .replace(/^@/, "")
    .toLowerCase();

  const inviteCode = String(p.inviteCode || "")
    .trim()
    .toUpperCase();

  if (fullName.length < 2 || fullName.length > 80) {
    throw new HttpsError("invalid-argument", "Enter a valid full name.");
  }

  if (!/^[a-z0-9_.]{3,24}$/.test(username) || username.includes("..")) {
    throw new HttpsError(
      "invalid-argument",
      "Username must be 3–24 characters using letters, numbers, _ or .",
    );
  }

  const photoPath = String(p.profilePhotoPath || "");

  if (photoPath && photoPath !== `profile_photos/${uid}/avatar.jpg`) {
    throw new HttpsError("invalid-argument", "Invalid profile photo path.");
  }

  let birthday = null;

  if (p.dob) {
    const dateText = String(p.dob);
    const parsed = new Date(`${dateText}T00:00:00Z`);

    if (
      !/^\d{4}-\d{2}-\d{2}$/.test(dateText) ||
      !Number.isFinite(parsed.getTime()) ||
      parsed.toISOString().slice(0, 10) !== dateText ||
      parsed.getTime() > Date.now()
    ) {
      throw new HttpsError(
        "invalid-argument",
        "Enter a valid date of birth (YYYY-MM-DD).",
      );
    }

    birthday = admin.firestore.Timestamp.fromDate(parsed);
  }

  // Client fitness profile (onboarding v2). Optional so older app builds keep working.
  const fitness = parseFitness(p.fitness, HttpsError);

  const db = admin.firestore();
  const FV = admin.firestore.FieldValue;

  const userRef = db.collection("users").doc(uid);
  const nameRef = db.collection("usernames").doc(username);
  const draftRef = db.collection("onboarding_drafts").doc(uid);

  return await db.runTransaction(async (tx) => {
    // All reads occur before any writes.
    const nameSnap = await tx.get(nameRef);
    const userSnap = await tx.get(userRef);
    const measureRef = db.collection("body_measurements").doc(`initial_${uid}`);
    const measureSnap = fitness ? await tx.get(measureRef) : null;

    if (nameSnap.exists && nameSnap.data().uid !== uid) {
      throw new HttpsError("already-exists", "That username is already taken.");
    }

    if (userSnap.exists && userSnap.data().onboardingComplete === true) {
      return { ok: true, alreadyCompleted: true };
    }

    const role = userSnap.data()?.role;

    if (role !== "coach" && role !== "client") {
      throw new HttpsError(
        "failed-precondition",
        "Choose Coach or Client before completing your profile.",
      );
    }
    let coachRef = null;
    let coachId = null;
    let invitationRef = null;
    let invitation = null;
    let relationshipRef = null;
    let relationshipSnap = null;

    // The coach is optional.
    if (role === "client" && inviteCode) {
      const inviteQuery = db
        .collection("invitations")
        .where("code", "==", inviteCode)
        .limit(1);

      const inviteResults = await tx.get(inviteQuery);

      if (inviteResults.empty) {
        throw new HttpsError("not-found", "The coach code is invalid.");
      }

      const inviteSnap = inviteResults.docs[0];
      invitationRef = inviteSnap.ref;
      invitation = inviteSnap.data();

      if (invitation.status !== "active") {
        throw new HttpsError(
          "failed-precondition",
          "This invitation is not active.",
        );
      }

      coachRef = invitation.coach;

      if (
        !coachRef ||
        typeof coachRef.path !== "string" ||
        !/^users\/[^/]+$/.test(coachRef.path)
      ) {
        throw new HttpsError(
          "failed-precondition",
          "This invitation has no valid coach.",
        );
      }

      coachId = coachRef.id;

      if (coachId === uid) {
        throw new HttpsError(
          "failed-precondition",
          "You cannot join yourself as a coach.",
        );
      }

      if (
        invitation.expiresAt &&
        invitation.expiresAt.toMillis() < Date.now()
      ) {
        throw new HttpsError(
          "failed-precondition",
          "This invitation has expired.",
        );
      }

      relationshipRef = db.collection("coach_clients").doc(`${coachId}_${uid}`);

      relationshipSnap = await tx.get(relationshipRef);

      const maxUses = invitation.maxUses;
      const useCount = invitation.useCount || 0;

      if (
        !relationshipSnap.exists &&
        Number.isInteger(maxUses) &&
        maxUses > 0 &&
        useCount >= maxUses
      ) {
        throw new HttpsError(
          "resource-exhausted",
          "This invitation has reached its limit.",
        );
      }
    }

    // Reserve username.
    tx.set(nameRef, {
      uid,
      reservedAt: FV.serverTimestamp(),
    });

    // Complete the profile using the role already saved in Firestore.
    const userData = {
      uid,
      display_name: fullName,
      username,
      username_lower: username,
      role,
      onboardingComplete: true,
      onboardingStep: "complete",
      onboarding_status: "complete",
      onboarding_completed_at: FV.serverTimestamp(),
    };

    if (role === "client") {
      userData.coach = coachRef;
    }

    if (role === "client" && fitness) {
      userData.unit_pref = fitness.unit;
      userData.notification_prefs = fitness.notifications;
      userData.health_integration = {
        provider: fitness.health.provider,
        status: fitness.health.status,
      };
    }

    if (photoPath) {
      userData.profilePhotoPath = photoPath;
    }

    tx.set(userRef, userData, { merge: true });

    // Save optional birthday privately.
    if (birthday) {
      tx.set(
        userRef.collection("private").doc("fitness"),
        {
          birthday,
          updated_at: FV.serverTimestamp(),
        },
        { merge: true },
      );
    }

    if (role === "client" && fitness) {
      tx.set(
        userRef.collection("private").doc("fitness"),
        {
          goals: [fitness.primaryGoal],
          primary_goal: fitness.primaryGoal,
          experience: fitness.experience,
          days_per_week: fitness.daysPerWeek,
          unit_pref: fitness.unit,
          height_cm: fitness.heightCm,
          // Display units chosen in onboarding (values are stored in cm / kg / the logged unit).
          height_unit: fitness.heightUnit,
          weight_unit: fitness.weightUnit,
          measurement_unit: fitness.measurementUnit,
          training_location: fitness.trainingLocation,
          equipment: fitness.equipment,
          limitations: fitness.limitations,
          health_integration: fitness.health,
          updated_at: FV.serverTimestamp(),
        },
        { merge: true },
      );

      // Starting measurement: fixed ID, written once so a retry never overwrites later data.
      if (!measureSnap.exists) {
        // The weight is stored exactly as entered (180 lb stays 180 lb), like every other weight log.
        const asEntered = fitness.weightValue !== null;
        tx.set(measureRef, {
          client: userRef,
          created_by: userRef,
          weight: asEntered ? fitness.weightValue : fitness.weightKg,
          weight_unit: asEntered ? fitness.weightUnit : "kg",
          height_cm: fitness.heightCm,
          target_weight: fitness.targetWeightKg,
          // Optional circumferences in cm; a measurement that wasn't taken is simply absent.
          ...fitness.circumferences,
          source: "onboarding",
          measured_at: FV.serverTimestamp(),
          notes: "Starting measurements (onboarding)",
        });
      }
    }

    // Only link a coach when a code was provided.
    if (coachRef && !relationshipSnap.exists) {
      tx.set(relationshipRef, {
        coach: coachRef,
        client: userRef,
        coach_id: coachId,
        client_id: uid,
        invitation: invitationRef,
        status: "active",
        joined_at: FV.serverTimestamp(),
      });

      tx.update(invitationRef, {
        useCount: FV.increment(1),
      });

      tx.set(
        db.collection("notifications").doc(`client_joined_${coachId}_${uid}`),
        {
          recipient: coachRef,
          recipient_id: coachId,
          client: userRef,
          type: "client_joined",
          title: "New client joined!",
          body: `${fullName} joined your training space.`,
          read: false,
          created_at: FV.serverTimestamp(),
        },
      );
    }

    tx.delete(draftRef);

    return {
      ok: true,
      coachId,
      onboardingPath: coachId ? "join_trainer" : "skip_trainer",
    };
  });
});

// ---- Onboarding v2 client fitness profile ----
function parseFitness(f, HttpsError) {
  if (f == null) return null;
  if (typeof f !== "object" || Array.isArray(f)) {
    throw new HttpsError("invalid-argument", "Invalid training information.");
  }
  // improve_fitness: onboarding Step 1 (2026-12-07). The older ids stay valid for existing clients and app builds.
  const GOALS = [
    "build_muscle",
    "lose_fat",
    "get_stronger",
    "improve_fitness",
    "improve_endurance",
    "feel_healthier",
  ];
  const SITES = [
    "chest",
    "waist",
    "hips",
    "upper_arm_left",
    "upper_arm_right",
    "thigh_left",
    "thigh_right",
    "neck",
    "shoulders",
    "forearm_left",
    "forearm_right",
    "calf_left",
    "calf_right",
  ];
  const LEVELS = ["beginner", "intermediate", "advanced"];
  const PLACES = ["full_gym", "home_gym", "minimal", "none"];
  const GEAR = ["barbells", "dumbbells", "machines", "bands", "cardio"];
  const PROVIDERS = ["apple_health", "health_connect", "none"];
  const STATUSES = [
    "connected",
    "partial",
    "denied",
    "unavailable",
    "skipped",
    "setup_required",
  ];
  const DATA = ["workouts", "steps", "heart_rate", "sleep", "weight"];
  const bad = (msg) => {
    throw new HttpsError("invalid-argument", msg);
  };
  const clip = (v, n) =>
    String(v || "")
      .trim()
      .slice(0, n);
  const num = (v) =>
    v === null || v === undefined || v === "" ? null : Number(v);
  const subset = (v, allowed) =>
    Array.isArray(v) ? [...new Set(v)].filter((x) => allowed.includes(x)) : [];

  if (!GOALS.includes(f.primaryGoal)) bad("Choose your main goal.");
  if (!LEVELS.includes(f.experience)) bad("Choose your training experience.");
  const daysPerWeek = Number(f.daysPerWeek);
  if (![2, 3, 4, 5].includes(daysPerWeek))
    bad("Choose how many days you train.");
  const unit = f.unit === "metric" ? "metric" : "imperial";
  const heightCm = num(f.heightCm);
  const weightKg = num(f.weightKg);
  if (!(heightCm >= 90 && heightCm <= 260)) bad("Check your height.");
  if (!(weightKg >= 25 && weightKg <= 400)) bad("Check your weight.");
  const targetWeightKg = num(f.targetWeightKg);
  if (
    targetWeightKg !== null &&
    !(targetWeightKg >= 25 && targetWeightKg <= 400)
  )
    bad("Check your goal weight.");
  if (!PLACES.includes(f.trainingLocation)) bad("Choose where you train.");

  // Onboarding Step 1 extras, all optional (older app builds don't send them).
  const weightUnit =
    f.weightUnit === "kg"
      ? "kg"
      : f.weightUnit === "lb"
        ? "lb"
        : unit === "metric"
          ? "kg"
          : "lb";
  let weightValue = num(f.weightValue);
  if (weightValue !== null) {
    const asKg = weightUnit === "kg" ? weightValue : weightValue * 0.45359237;
    // Must describe the same weight as weightKg; otherwise fall back to kg.
    if (!Number.isFinite(asKg) || Math.abs(asKg - weightKg) > 0.5)
      weightValue = null;
    else weightValue = Math.round(weightValue * 10) / 10;
  }
  const circumferences = {};
  const m =
    f.measurementsCm &&
    typeof f.measurementsCm === "object" &&
    !Array.isArray(f.measurementsCm)
      ? f.measurementsCm
      : {};
  for (const k of SITES) {
    const v = num(m[k]);
    if (v === null) continue;
    if (!(v >= 5 && v <= 250)) bad("Check your measurements.");
    circumferences[k + "_cm"] = Math.round(v * 10) / 10;
  }

  const lim =
    f.limitations && typeof f.limitations === "object" ? f.limitations : {};
  const h = f.health && typeof f.health === "object" ? f.health : {};
  const n =
    f.notifications && typeof f.notifications === "object"
      ? f.notifications
      : {};
  const r1 = (v) => Math.round(v * 10) / 10;

  return {
    primaryGoal: f.primaryGoal,
    experience: f.experience,
    daysPerWeek,
    unit,
    heightCm: r1(heightCm),
    weightKg: r1(weightKg),
    targetWeightKg: targetWeightKg === null ? null : r1(targetWeightKg),
    heightUnit:
      f.heightUnit === "cm"
        ? "cm"
        : f.heightUnit === "ft"
          ? "ft"
          : unit === "metric"
            ? "cm"
            : "ft",
    weightUnit,
    weightValue,
    measurementUnit:
      f.measurementUnit === "cm"
        ? "cm"
        : f.measurementUnit === "in"
          ? "in"
          : unit === "metric"
            ? "cm"
            : "in",
    circumferences,
    trainingLocation: f.trainingLocation,
    equipment: subset(f.equipment, GEAR),
    limitations: {
      description: clip(lim.description, 500),
      body_area: clip(lim.bodyArea, 80),
      avoid: clip(lim.avoid, 500),
      notes: clip(lim.notes, 1000),
    },
    health: {
      provider: PROVIDERS.includes(h.provider) ? h.provider : "none",
      status: STATUSES.includes(h.status) ? h.status : "skipped",
      categories: subset(h.categories, DATA),
    },
    notifications: {
      coach_messages: n.coachMessages !== false,
      workout_reminders: n.workoutReminders !== false,
    },
  };
}
