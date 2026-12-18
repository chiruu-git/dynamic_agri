
'use strict';

/**
 * Transport Request Service — PostgreSQL implementation.
 * Includes Uber-style distance and vehicle-based fare estimation.
 */

const TRRepo = require('../../db/repositories/transport_request.repository');
const CropRepo = require('../../db/repositories/crop.repository');
const ApiError = require('../../utils/ApiError');
const { HTTP_STATUS } = require('../../constants/httpStatus.constants');
const { assertExists } = require('../../utils/ownershipCheck');
const AuditLog = require('../auditlog/auditlog.service');
const { AUDIT_EVENTS } = require('../../constants/auditEvents.constants');
const {
  REQUEST_STATUS,
  REQUEST_VALID_TRANSITIONS,
} = require('../../constants/requestStatus.constants');
const { ADMIN_ROLES, ROLES } = require('../../constants/roles.constants');

const { calculateFare, estimateDurationSeconds } = require('../../services/pricingService');
const { getRoadDistanceKm } = require('../../services/routeDistanceService');
const { pgPool } = require('../../config/postgres');

/**
 * Calculate a fare estimate.
 * Requires pickup/destination coordinates and a selected vehicle.
 * Does not create or save a transport request.
 */
const getTransportQuote = async (data) => {
  if (!data || !data.preferredVehicleType) {
    throw new ApiError(
      HTTP_STATUS.BAD_REQUEST,
      'Select a vehicle type to calculate the fare.'
    );
  }

  if (!Number.isFinite(data.quantityTonnes) || data.quantityTonnes <= 0) {
    throw new ApiError(
      HTTP_STATUS.BAD_REQUEST,
      'A valid cargo quantity in tonnes is required.'
    );
  }

  let route;

  try {
    route = await getRoadDistanceKm(
      data.pickupLocation,
      data.destination
    );
  } catch (error) {
    throw new ApiError(
      HTTP_STATUS.BAD_REQUEST,
      `Could not calculate route distance: ${error.message}`
    );
  }

  if (!Number.isFinite(route.distanceKm) || route.distanceKm <= 0) {
    throw new ApiError(HTTP_STATUS.BAD_REQUEST, 'The pickup and destination must have a driving distance greater than zero.');
  }

  const { rows } = await pgPool.query(
    `SELECT key, value FROM pricing_config
     WHERE key IN ('VEHICLE_RATE_PER_KM_PER_TONNE', 'BASE_TRANSPORT_TARIFF_PER_KM')`
  );
  const config = Object.fromEntries(rows.map((row) => [row.key, row.value]));
  const { VEHICLE_BASE_RATES } = require('../../constants/vehicleTypes.constants');
  const vehicleRate = Number(config.VEHICLE_RATE_PER_KM_PER_TONNE?.[data.preferredVehicleType]);
  const baseRate = Number(config.BASE_TRANSPORT_TARIFF_PER_KM);
  // A legacy base tariff scales the default vehicle rates proportionally.
  const configuredRate = vehicleRate > 0 ? vehicleRate
    : baseRate > 0 ? baseRate * VEHICLE_BASE_RATES[data.preferredVehicleType] / VEHICLE_BASE_RATES.TRUCK
    : undefined;

  return {
    ...calculateFare(route.distanceKm, data.preferredVehicleType, data.quantityTonnes, configuredRate),
    estimatedDurationSeconds: estimateDurationSeconds(route.distanceKm, data.preferredVehicleType, route.durationSeconds),
    pickupLabel: route.pickupLabel,
    destinationLabel: route.destinationLabel,
    routeSource: route.source,
  };
};

/**
 * Create a draft transport request with a server-calculated estimate when
 * a vehicle is selected.
 */
const createRequest = async (requesterId, data, actor) => {
  const crop = await CropRepo.findById(data.cropId);
  assertExists(crop, 'Crop');

  if (!crop.isActive) {
    throw new ApiError(
      HTTP_STATUS.UNPROCESSABLE_ENTITY,
      'Selected crop is not active.'
    );
  }

  const now = new Date();

  if (new Date(data.requestedPickupTime) < now) {
    throw new ApiError(
      HTTP_STATUS.BAD_REQUEST,
      'Pickup time cannot be in the past.'
    );
  }

  const routeEstimate = data.preferredVehicleType
    ? await getTransportQuote(data) : null;
  const request = await TRRepo.create({
    requesterId,
    routeEstimate,
    cropId: data.cropId,
    cropName: crop.name,
    cropCategory: crop.category,
    perishabilityLevel: crop.perishabilityLevel,
    quantityTonnes: data.quantityTonnes,
    unit: data.unit,
    pickupLocation: data.pickupLocation,
    destination: data.destination,
    requestedPickupTime: new Date(data.requestedPickupTime),
    deliveryDeadline: new Date(data.deliveryDeadline),
    preferredVehicleType: data.preferredVehicleType,
    budgetMax: data.budgetMax,
    specialRequirements: data.specialRequirements,
    notes: data.notes,
    status: REQUEST_STATUS.DRAFT,
  });

  AuditLog.log({
    eventType: AUDIT_EVENTS.SHIPMENT_CREATED,
    actorId: actor._id,
    actorRole: actor.role,
    targetId: request._id,
    targetModel: 'TransportRequest',
    description: `Transport request created by ${actor.email} for ${crop.name}`,
    ipAddress: actor._ipAddress,
  });

  return request;
};

const submitRequest = async (requestId, actorId) => {
  const request = await TRRepo.findById(requestId);
  assertExists(request, 'Transport request');

  if (String(request.requesterId) !== String(actorId)) {
    throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Access denied.');
  }

  const allowed = REQUEST_VALID_TRANSITIONS[request.status] || [];

  if (!allowed.includes(REQUEST_STATUS.OPEN)) {
    throw new ApiError(
      HTTP_STATUS.UNPROCESSABLE_ENTITY,
      `Request cannot transition from ${request.status} to OPEN.`
    );
  }

  return TRRepo.updateById(requestId, {
    status: REQUEST_STATUS.OPEN,
  });
};

const listRequests = async (query, actor) => {
  const {
    page,
    limit,
    sort,
    order,
    status,
    requesterId,
    cropId,
  } = query;

  const opts = {
    page,
    limit,
    sort,
    order,
    cropId,
  };

  if (actor.role === ROLES.LOGISTICS_PROVIDER) {
    const providerVisibleStatuses = [
      REQUEST_STATUS.OPEN,
      REQUEST_STATUS.MATCHED,
    ];
    if (status && !providerVisibleStatuses.includes(status)) {
      throw new ApiError(
        HTTP_STATUS.FORBIDDEN,
        'Logistics providers can only view open or matched transport requests.'
      );
    }
    opts.statuses = status ? [status] : providerVisibleStatuses;
  } else {
    opts.status = status;
  }

  if (!ADMIN_ROLES.includes(actor.role) && actor.role !== ROLES.LOGISTICS_PROVIDER) {
    opts.requesterId = actor._id;
  } else if (ADMIN_ROLES.includes(actor.role) && requesterId) {
    opts.requesterId = requesterId;
  }

  return TRRepo.list(opts);
};

const getRequestById = async (requestId, actor) => {
  const request = await TRRepo.findById(requestId, {
    withCrop: true,
    withRequester: true,
  });

  assertExists(request, 'Transport request');

  if (!ADMIN_ROLES.includes(actor.role)) {
    const ownerId =
      typeof request.requesterId === 'object'
        ? (request.requesterId._id || request.requesterId.id)
        : request.requesterId;

    if (String(ownerId) !== String(actor._id)) {
      throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Access denied.');
    }
  }

  return request;
};

const updateRequest = async (requestId, updates, actorId) => {
  const request = await TRRepo.findById(requestId);
  assertExists(request, 'Transport request');

  if (String(request.requesterId) !== String(actorId)) {
    throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Access denied.');
  }

  const editableStatuses = [
    REQUEST_STATUS.DRAFT,
    REQUEST_STATUS.OPEN,
  ];

  if (!editableStatuses.includes(request.status)) {
    throw new ApiError(
      HTTP_STATUS.UNPROCESSABLE_ENTITY,
      'Cannot edit a request that is already matched, booked, or further along.'
    );
  }

  const fields = {};

  if (updates.quantityTonnes !== null && updates.quantityTonnes !== undefined) {
    fields.quantityTonnes = updates.quantityTonnes;
  }

  if (updates.unit !== null && updates.unit !== undefined) {
    fields.unit = updates.unit;
  }

  if (updates.preferredVehicleType !== null && updates.preferredVehicleType !== undefined) {
    fields.preferredVehicleType = updates.preferredVehicleType;
  }

  if (updates.budgetMax !== null && updates.budgetMax !== undefined) {
    fields.budgetMax = updates.budgetMax;
  }

  if (updates.specialRequirements !== null && updates.specialRequirements !== undefined) {
    fields.specialRequirements = updates.specialRequirements;
  }

  if (updates.notes !== null && updates.notes !== undefined) {
    fields.notes = updates.notes;
  }

  if (updates.requestedPickupTime !== null && updates.requestedPickupTime !== undefined) {
    fields.requestedPickupTime = new Date(updates.requestedPickupTime);
  }

  if (updates.deliveryDeadline !== null && updates.deliveryDeadline !== undefined) {
    fields.deliveryDeadline = new Date(updates.deliveryDeadline);
  }

  if (updates.pickupLocation) {
    const p = updates.pickupLocation;
    Object.assign(fields, { pickupAddress: p.address, pickupCity: p.city ?? null,
      pickupState: p.state ?? null, pickupLng: p.coordinates?.[0] ?? null,
      pickupLat: p.coordinates?.[1] ?? null });
  }
  if (updates.destination) {
    const p = updates.destination;
    Object.assign(fields, { destinationAddress: p.address, destinationCity: p.city ?? null,
      destinationState: p.state ?? null, destinationLng: p.coordinates?.[0] ?? null,
      destinationLat: p.coordinates?.[1] ?? null });
  }

  if (updates.quantityTonnes !== undefined || updates.preferredVehicleType !== undefined ||
      updates.pickupLocation || updates.destination) {
    const vehicle = updates.preferredVehicleType ?? request.preferredVehicleType;
    fields.routeEstimate = vehicle ? await getTransportQuote({
      pickupLocation: updates.pickupLocation ?? request.pickupLocation,
      destination: updates.destination ?? request.destination,
      quantityTonnes: updates.quantityTonnes ?? request.quantityTonnes,
      preferredVehicleType: vehicle,
    }) : null;
  }

  return TRRepo.updateById(requestId, fields);
};

const cancelRequest = async (requestId, actorId, reason) => {
  const request = await TRRepo.findById(requestId);
  assertExists(request, 'Transport request');

  if (String(request.requesterId) !== String(actorId)) {
    throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Access denied.');
  }

  const allowed = REQUEST_VALID_TRANSITIONS[request.status] || [];

  if (!allowed.includes(REQUEST_STATUS.CANCELLED)) {
    throw new ApiError(
      HTTP_STATUS.UNPROCESSABLE_ENTITY,
      `Request cannot be cancelled from status: ${request.status}.`
    );
  }

  const fields = {
    status: REQUEST_STATUS.CANCELLED,
  };

  if (reason) {
    fields.cancellationReason = reason;
  }

  return TRRepo.updateById(requestId, fields);
};

module.exports = {
  createRequest,
  getTransportQuote,
  submitRequest,
  listRequests,
  getRequestById,
  updateRequest,
  cancelRequest,
};
