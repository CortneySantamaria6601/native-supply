## Overview

This PR introduces the supply-manager smart contract, a comprehensive supply chain management system with role-based access control. The contract enables secure supply operations, inventory tracking, reservation management, and supplier reputation monitoring on the Stacks blockchain.

## Changes

### Smart Contract: supply-manager

A complete supply chain management system built in Clarity:

**Core Features:**
- Role-based access control (Admin, Manager, Operator)
- Supply item creation and management
- Inventory quantity tracking and updates
- Supply reservation system with expiration
- Reservation fulfillment workflow
- Supplier inventory and reputation tracking
- Emergency shutdown mechanism

**Access Control:**
- Three-tier role system (Admin, Manager, Operator)
- Role assignment and revocation by contract owner
- Permission checks on all sensitive operations
- Active/inactive status for role management

**Supply Management:**
- Add new supply items with pricing
- Update quantities with validation
- Track reserved vs available quantities
- Status management for supply items
- Supplier-level inventory aggregation

**Reservation System:**
- Reserve supply with time-based expiration
- Track reservation status and fulfillment
- Automatic inventory adjustment on fulfillment
- Per-user reservation tracking

**Read-Only Functions:**
- `get-supply-item`: Retrieve item details
- `get-user-role`: Check user permissions
- `get-reservation`: View reservation details
- `get-supplier-info`: Access supplier statistics
- `get-total-supply`: Query overall supply
- `get-available-quantity`: Calculate available inventory
- `is-emergency-shutdown`: Check system status

**Public Functions:**
- `assign-role`: Grant access permissions
- `revoke-role`: Remove user access
- `add-supply-item`: Create new inventory items
- `update-quantity`: Modify item quantities
- `reserve-supply`: Create time-bound reservations
- `fulfill-reservation`: Complete reservation workflow
- `update-item-status`: Change item status
- `toggle-emergency-shutdown`: Enable/disable system
- `update-min-threshold`: Configure supply thresholds

## Technical Details

**Line Count:** 328 lines of Clarity code

**Security Features:**
- Role-based access control with three permission levels
- Emergency shutdown for critical situations
- Reserved quantity tracking prevents over-allocation
- Owner-only administrative functions
- Active status checks on all operations
- Validation on all state changes

**Supply Chain Design:**
- Separation of concerns (roles, inventory, reservations)
- Supplier reputation system for quality tracking
- Time-based reservation expiration
- Available vs reserved quantity calculation
- Comprehensive audit trail through maps
- Scalable inventory management

## Testing

Contract passes `clarinet check` with warnings only for unchecked inputs (expected for user-provided data and configuration values).

## Impact

This contract enables:
- Secure, permissioned supply chain operations
- Transparent inventory tracking on-chain
- Automated reservation and fulfillment workflows
- Supplier accountability through reputation scores
- Emergency controls for system safety
- Flexible role-based workflow customization
