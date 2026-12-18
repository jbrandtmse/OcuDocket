/// The role and the account of the Tableau workbook: the role OcuDocket_TableauReader reads exactly the three views of the schema
/// OcuDocket_BI_Tableau (the suppliers, their late shipments and the sales orders at stake) over an SQL connection, and the account
/// ocudocket_tableau holds only that role. It is the sibling of the Superset reader (OcuDocket.Ops.BiReaderRole) and changes
/// parameters only: the role holds no resource and the SQL privilege SELECT on the views of Tables, nothing else. The account is
/// made only when the environment variable OCUDOCKET_TABLEAU_PASSWORD is not empty (an install with OCUDOCKET_TABLEAU=1), so a
/// plain stack and the package manager's install have the role and no account. The password is never logged or returned.
Class OcuDocket.Ops.TableauReaderRole Extends OcuDocket.Ops.BiReaderRole
{

Parameter Step = "0";

Parameter RoleName = "OcuDocket_TableauReader";

Parameter Description = "OcuDocket: reads the three views of the Tableau workbook over SQL";

/// The views the role may SELECT from, separated by commas.
Parameter Tables = "OcuDocket_BI_Tableau.Suppliers,OcuDocket_BI_Tableau.LateShipments,OcuDocket_BI_Tableau.OrdersAtStake";

Parameter AccountName = "ocudocket_tableau";

Parameter FullName = "OcuDocket Tableau reader";

Parameter PasswordVariable = "OCUDOCKET_TABLEAU_PASSWORD";

}
