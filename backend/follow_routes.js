"use strict";

const express = require("express");

function createFollowRouter({
  db,
  Timestamp,
  requireFirebaseAuth
}) {
  if (!db || !Timestamp || !requireFirebaseAuth) {
    throw new Error("Follow router dependencies are missing");
  }

  const router = express.Router();

  return router;
}

module.exports = createFollowRouter;
